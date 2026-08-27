import 'dart:async';
import 'dart:io';

import 'package:airdown/core/components/resumable_download.dart';
import 'package:airdown/core/components/component_models.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

class StreamClient extends http.BaseClient {
  final Future<http.StreamedResponse> Function(http.BaseRequest) handler;
  StreamClient(this.handler);
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      handler(request);
}

void main() {
  late Directory directory;
  late File file;
  final bytes = List<int>.generate(100, (i) => i);
  final digest = sha256.convert(bytes).toString();
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('airdown_resume_test_');
    file = File('${directory.path}/ffmpeg-$digest.part');
  });
  tearDown(() => directory.delete(recursive: true));

  http.StreamedResponse full([List<int>? body]) => http.StreamedResponse(
    Stream.value(body ?? bytes),
    200,
    contentLength: (body ?? bytes).length,
  );
  http.StreamedResponse partial(int start, {String? range}) =>
      http.StreamedResponse(
        Stream.value(bytes.sublist(start)),
        206,
        contentLength: bytes.length - start,
        headers: {'content-range': range ?? 'bytes $start-99/100'},
      );
  Future<void> download(StreamClient client, {bool Function()? cancelled}) =>
      ResumableDownload(
        client,
        timeout: const Duration(milliseconds: 100),
      ).download(
        file: file,
        url: 'https://primary.test/file.zip',
        expectedSha256: digest,
        isCancelled: cancelled ?? () => false,
        resolveMirror: () async => 'https://mirror.test/file.zip',
      );

  test('continues a broken response from the last persisted byte', () async {
    var calls = 0;
    Stream<List<int>> broken() async* {
      yield bytes.sublist(0, 40);
      throw const SocketException('connection lost');
    }

    final client = StreamClient((request) async {
      calls++;
      if (calls == 1) {
        return http.StreamedResponse(broken(), 200, contentLength: 100);
      }
      expect(request.headers['Range'], 'bytes=40-');
      return partial(40);
    });
    await download(client);
    expect(await file.readAsBytes(), bytes);
    expect(calls, 2);
  });

  test('aborts timed-out requests before starting another attempt', () async {
    var aborted = 0;
    final allAborted = Completer<void>();
    await expectLater(
      download(
        StreamClient((request) async {
          await (request as http.Abortable).abortTrigger;
          aborted++;
          if (aborted == 3) allAborted.complete();
          throw http.RequestAbortedException(request.url);
        }),
      ),
      throwsA(isA<TimeoutException>()),
    );
    await allAborted.future.timeout(const Duration(seconds: 1));
    expect(aborted, 3);
    expect(await file.exists(), isFalse);
  });

  test(
    'keeps partial data after all failures and resumes in a new instance',
    () async {
      await file.writeAsBytes(bytes.sublist(0, 40));
      await expectLater(
        download(
          StreamClient((_) async => throw const SocketException('offline')),
        ),
        throwsA(isA<SocketException>()),
      );
      expect(await file.length(), 40);
      await download(
        StreamClient((request) async {
          expect(request.headers['Range'], 'bytes=40-');
          return partial(40);
        }),
      );
      expect(await file.readAsBytes(), bytes);
    },
  );

  test(
    'uses the mirror after two primary failures without losing progress',
    () async {
      await file.writeAsBytes(bytes.sublist(0, 30));
      final hosts = <String>[];
      await download(
        StreamClient((request) async {
          hosts.add(request.url.host);
          if (request.url.host == 'primary.test') {
            return http.StreamedResponse(Stream.value([]), 503);
          }
          expect(request.headers['Range'], 'bytes=30-');
          return partial(30);
        }),
      );
      expect(hosts, ['primary.test', 'primary.test', 'mirror.test']);
      expect(await file.readAsBytes(), bytes);
    },
  );

  test('overwrites instead of appending if the server ignores Range', () async {
    await file.writeAsBytes(bytes.sublist(0, 40));
    await download(StreamClient((_) async => full()));
    expect(await file.readAsBytes(), bytes);
  });

  test('rejects wrong Content-Range without appending its body', () async {
    await file.writeAsBytes(bytes.sublist(0, 40));
    var calls = 0;
    await download(
      StreamClient((request) async {
        expect(request.headers['Range'], 'bytes=40-');
        return ++calls == 1
            ? partial(40, range: 'bytes 0-59/100')
            : partial(40);
      }),
    );
    expect(calls, 2);
    expect(await file.readAsBytes(), bytes);
  });

  test('restarts an invalid local range after HTTP 416', () async {
    await file.writeAsBytes([...bytes, 255]);
    var calls = 0;
    await download(
      StreamClient((request) async {
        if (++calls == 1) return http.StreamedResponse(Stream.value([]), 416);
        expect(request.headers.containsKey('Range'), isFalse);
        return full();
      }),
    );
    expect(await file.readAsBytes(), bytes);
  });

  test(
    'reuses a complete verified file without another HTTP request',
    () async {
      await file.writeAsBytes(bytes);
      await download(
        StreamClient((_) async => throw StateError('must not request')),
      );
      expect(await file.readAsBytes(), bytes);
    },
  );

  test(
    'detects truncated 200 bodies even if the stream ends normally',
    () async {
      var calls = 0;
      await download(
        StreamClient((request) async {
          if (++calls == 1) {
            return http.StreamedResponse(
              Stream.value(bytes.sublist(0, 40)),
              200,
              contentLength: 100,
            );
          }
          expect(request.headers['Range'], 'bytes=40-');
          return partial(40);
        }),
      );
      expect(await file.readAsBytes(), bytes);
    },
  );

  test(
    'discards corrupt data and verifies the next response from scratch',
    () async {
      var calls = 0;
      await download(
        StreamClient((request) async {
          expect(request.headers.containsKey('Range'), isFalse);
          return ++calls == 1 ? full(List.filled(100, 255)) : full();
        }),
      );
      expect(await file.readAsBytes(), bytes);
    },
  );

  test('never accepts a bad checksum from any source', () async {
    await expectLater(
      download(StreamClient((_) async => full([1, 2, 3]))),
      throwsA(isA<ComponentHashMismatchException>()),
    );
    expect(await file.exists(), isFalse);
  });

  test(
    'cancellation preserves partial bytes and prevents further requests',
    () async {
      await file.writeAsBytes(bytes.sublist(0, 40));
      await expectLater(
        download(
          StreamClient((_) async => throw StateError('must not request')),
          cancelled: () => true,
        ),
        throwsStateError,
      );
      expect(await file.length(), 40);
    },
  );

  test('progress includes bytes restored from a previous attempt', () async {
    await file.writeAsBytes(bytes.sublist(0, 40));
    final progress = <double>[];
    await ResumableDownload(StreamClient((_) async => partial(40))).download(
      file: file,
      url: 'https://primary.test/file.zip',
      expectedSha256: digest,
      isCancelled: () => false,
      resolveMirror: () async => null,
      onProgress: (value, downloaded, total) => progress.add(value),
    );
    expect(progress.first, .4);
    expect(progress.last, 1);
  });
}
