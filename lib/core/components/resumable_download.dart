import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import '../diagnostics/app_diagnostics.dart';
import 'component_models.dart';

/// Keeps partial bytes across attempts. The caller must key [file] by SHA-256.
class ResumableDownload {
  final http.Client client;
  final Duration timeout;

  const ResumableDownload(
    this.client, {
    this.timeout = const Duration(seconds: 30),
  });

  Future<void> download({
    required File file,
    required String url,
    required String expectedSha256,
    required bool Function() isCancelled,
    required Future<String?> Function() resolveMirror,
    void Function(double progress, int downloaded, int total)? onProgress,
  }) async {
    // A prior run may have downloaded everything but failed during installation.
    if (await file.exists() && await _matchesHash(file, expectedSha256)) {
      final length = await file.length();
      onProgress?.call(1, length, length);
      return;
    }
    var source = url;
    for (var attempt = 0; attempt < 3; attempt++) {
      if (isCancelled()) throw StateError('Component download closed');
      if (attempt == 2) {
        final mirror = await resolveMirror();
        if (mirror != null) source = mirror;
      }
      try {
        await _transfer(file, source, isCancelled, onProgress);
        if (!await _matchesHash(file, expectedSha256)) {
          final actual = (await sha256.bind(file.openRead()).first).toString();
          await file.delete(); // Never keep corrupt bytes for the next resume.
          throw ComponentHashMismatchException(
            expected: expectedSha256,
            actual: actual,
          );
        }
        return;
      } catch (error, stackTrace) {
        AppDiagnostics.record(
          'components.download_attempt_failed',
          error: error,
          stackTrace: stackTrace,
          data: {'host': Uri.parse(source).host, 'attempt': attempt + 1},
        );
        // Disk errors are not fixed by another network request.
        if (isCancelled() || error is FileSystemException || attempt == 2) {
          rethrow;
        }
      }
    }
  }

  Future<bool> _matchesHash(File file, String expected) async =>
      (await sha256.bind(file.openRead()).first).toString() == expected;

  Future<void> _transfer(
    File file,
    String source,
    bool Function() isCancelled,
    void Function(double, int, int)? onProgress,
  ) async {
    final offset = await file.exists() ? await file.length() : 0;
    final aborted = Completer<void>();
    final request = http.AbortableRequest(
      'GET',
      Uri.parse(source),
      abortTrigger: aborted.future,
    );
    request.headers.addAll({
      'User-Agent': 'AirDown-component-updater',
      'Accept-Encoding': 'identity',
      if (offset > 0) 'Range': 'bytes=$offset-',
    });
    final response = await client
        .send(request)
        .timeout(
          timeout,
          onTimeout: () {
            // A Future timeout alone leaves the underlying connection running.
            aborted.complete();
            throw TimeoutException(
              'Component response headers timed out',
              timeout,
            );
          },
        );
    var append = false;
    var total = response.contentLength ?? 0;
    if (response.statusCode == 206) {
      final range = RegExp(r'^bytes (\d+)-(\d+)/(\d+)$')
          .firstMatch(response.headers['content-range'] ?? '');
      if (range == null ||
          int.parse(range[1]!) != offset ||
          int.parse(range[2]!) < offset ||
          int.parse(range[3]!) <= int.parse(range[2]!)) {
        await response.stream.listen(null).cancel();
        throw const HttpException('Invalid resume Content-Range');
      }
      final rangeLength = int.parse(range[2]!) - offset + 1;
      if (response.contentLength != null &&
          response.contentLength != rangeLength) {
        await response.stream.listen(null).cancel();
        throw const HttpException('Inconsistent resume Content-Length');
      }
      append = true;
      total = int.parse(range[3]!);
    } else if (response.statusCode != 200) {
      await response.stream.listen(null).cancel();
      if (response.statusCode == 416 && await file.exists()) {
        // Complete files were already hash-checked. This partial is invalid.
        await file.delete();
      }
      throw HttpException('Component download HTTP ${response.statusCode}');
    }
    // A server ignoring Range returns 200: overwrite, never append twice.
    late final RandomAccessFile output;
    try {
      output = await file.open(mode: append ? FileMode.append : FileMode.write);
    } catch (_) {
      await response.stream.listen(null).cancel();
      rethrow;
    }
    var downloaded = append ? offset : 0;
    try {
      if (total > 0) onProgress?.call(downloaded / total, downloaded, total);
      await for (final chunk in response.stream.timeout(timeout)) {
        if (isCancelled()) throw StateError('Component download closed');
        await output.writeFrom(chunk);
        downloaded += chunk.length;
        if (total > 0) {
          onProgress?.call((downloaded / total).clamp(0, 1), downloaded, total);
        }
      }
      if (total > 0 && downloaded != total) {
        throw const HttpException('Incomplete component download');
      }
    } finally {
      await output.close();
    }
  }
}
