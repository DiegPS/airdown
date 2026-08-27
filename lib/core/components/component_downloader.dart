import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import 'component_manager.dart';
import 'component_models.dart';
import 'resumable_download.dart';
import '../diagnostics/app_diagnostics.dart';

class ComponentReleaseInfo {
  final String sourceReleaseTag;
  final String releaseChannel;
  final String assetName;
  final String downloadUrl;
  final String sha256;
  final int sizeBytes;

  const ComponentReleaseInfo({
    required this.sourceReleaseTag,
    required this.releaseChannel,
    required this.assetName,
    required this.downloadUrl,
    required this.sha256,
    required this.sizeBytes,
  });

  bool get isArchive => assetName.toLowerCase().endsWith('.zip');
}

class _CachedRelease {
  final ComponentReleaseInfo release;
  final DateTime fetchedAt;
  const _CachedRelease(this.release, this.fetchedAt);
}

class ComponentDownloader {
  final ComponentManager componentManager;
  final http.Client httpClient;
  final bool _ownsHttpClient;
  final Map<ComponentType, _CachedRelease> _cache = {};
  bool _closed = false;
  static final Map<ComponentType, Future<void>> _downloadTails = {};

  ComponentDownloader({required this.componentManager, http.Client? httpClient})
    : httpClient = httpClient ?? http.Client(),
      _ownsHttpClient = httpClient == null;

  static const Map<ComponentType, String> officialReleaseApis = {
    ComponentType.ytDlp:
        'https://api.github.com/repos/yt-dlp/yt-dlp/releases/latest',
    ComponentType.deno:
        'https://api.github.com/repos/denoland/deno/releases/latest',
  };

  static const _ffmpegReleaseVersionUrl =
      'https://www.gyan.dev/ffmpeg/builds/ffmpeg-release-essentials.zip.ver';
  static const _ffmpegReleaseChecksumUrl =
      'https://www.gyan.dev/ffmpeg/builds/ffmpeg-release-essentials.zip.sha256';
  static const _ffmpegReleaseDownloadUrl =
      'https://www.gyan.dev/ffmpeg/builds/ffmpeg-release-essentials.zip';

  static const Map<ComponentType, String> _assetNames = {
    ComponentType.ytDlp: 'yt-dlp.exe',
    ComponentType.ffmpeg: 'ffmpeg-release-essentials.zip',
    ComponentType.deno: 'deno-x86_64-pc-windows-msvc.zip',
  };

  static const Map<ComponentType, String> _channels = {
    ComponentType.ytDlp: 'stable',
    ComponentType.ffmpeg: 'stable',
    ComponentType.deno: 'stable',
  };

  Map<String, String> get _githubHeaders => const {
    'Accept': 'application/vnd.github+json',
    'X-GitHub-Api-Version': '2022-11-28',
    'User-Agent': 'AirDown-component-updater',
  };

  Future<T> _serialize<T>(
    ComponentType type,
    Future<T> Function() action,
  ) async {
    final previous = _downloadTails[type] ?? Future<void>.value();
    final gate = Completer<void>();
    _downloadTails[type] = gate.future;
    await previous.catchError((_) {});
    try {
      return await action();
    } finally {
      gate.complete();
      if (identical(_downloadTails[type], gate.future)) {
        _downloadTails.remove(type);
      }
    }
  }

  Future<String> fetchLatestVersion(ComponentType type) async =>
      (await fetchLatestRelease(type)).sourceReleaseTag;

  Future<ComponentReleaseInfo> fetchLatestRelease(
    ComponentType type, {
    bool forceRefresh = false,
  }) async {
    final cached = _cache[type];
    if (!forceRefresh &&
        cached != null &&
        DateTime.now().difference(cached.fetchedAt) <
            const Duration(minutes: 5)) {
      return cached.release;
    }
    if (type == ComponentType.ffmpeg) {
      ComponentReleaseInfo release;
      try {
        release = await _fetchFfmpegStableRelease();
      } catch (error, stackTrace) {
        if (_closed) rethrow;
        AppDiagnostics.record(
          'components.ffmpeg_metadata_fallback',
          error: error,
          stackTrace: stackTrace,
        );
        release = await _fetchFfmpegMirror();
      }
      _cache[type] = _CachedRelease(release, DateTime.now());
      return release;
    }
    final response = await httpClient
        .get(Uri.parse(officialReleaseApis[type]!), headers: _githubHeaders)
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw HttpException(
        'No se pudo consultar ${type.name}: HTTP ${response.statusCode}.',
      );
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> || decoded['tag_name'] is! String) {
      throw const FormatException(
        'La publicación oficial tiene un formato inválido.',
      );
    }
    final publishedTag = decoded['tag_name'] as String;
    final assets = (decoded['assets'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final assetName = _assetNames[type]!;
    final asset = assets.cast<Map<String, dynamic>?>().firstWhere(
      (item) => item?['name'] == assetName,
      orElse: () => null,
    );
    if (asset == null || asset['browser_download_url'] is! String) {
      throw FormatException(
        'La publicación $publishedTag no contiene el asset oficial $assetName.',
      );
    }
    var digest = asset['digest']?.toString();
    if (digest == null ||
        !RegExp(r'^sha256:[a-fA-F0-9]{64}$').hasMatch(digest)) {
      digest = await _fetchPublishedChecksum(assetName, assets);
    }
    if (digest == null) {
      throw FormatException(
        'GitHub no publicó un SHA-256 verificable para $assetName. La instalación fue cancelada.',
      );
    }
    final release = ComponentReleaseInfo(
      sourceReleaseTag: publishedTag,
      releaseChannel: _channels[type]!,
      assetName: assetName,
      downloadUrl: asset['browser_download_url'] as String,
      sha256: digest.replaceFirst('sha256:', '').toLowerCase(),
      sizeBytes: (asset['size'] as num?)?.toInt() ?? 0,
    );
    _cache[type] = _CachedRelease(release, DateTime.now());
    return release;
  }

  Future<ComponentReleaseInfo> _fetchFfmpegStableRelease() async {
    final responses = await Future.wait([
      httpClient
          .get(
            Uri.parse(_ffmpegReleaseVersionUrl),
            headers: {'User-Agent': _githubHeaders['User-Agent']!},
          )
          .timeout(const Duration(seconds: 20)),
      httpClient
          .get(
            Uri.parse(_ffmpegReleaseChecksumUrl),
            headers: {'User-Agent': _githubHeaders['User-Agent']!},
          )
          .timeout(const Duration(seconds: 20)),
    ]);
    final versionResponse = responses[0];
    final checksumResponse = responses[1];
    if (versionResponse.statusCode != 200) {
      throw HttpException(
        'No se pudo consultar la versión estable de FFmpeg: HTTP ${versionResponse.statusCode}.',
      );
    }
    if (checksumResponse.statusCode != 200) {
      throw HttpException(
        'No se pudo verificar FFmpeg: HTTP ${checksumResponse.statusCode}.',
      );
    }

    final version = versionResponse.body.trim();
    if (!RegExp(r'^\d+\.\d+(?:\.\d+)?$').hasMatch(version)) {
      throw const FormatException(
        'La fuente estable de FFmpeg devolvió una versión inválida.',
      );
    }
    final checksum = RegExp(r'\b([a-fA-F0-9]{64})\b')
        .firstMatch(checksumResponse.body)
        ?.group(1);
    if (checksum == null) {
      throw const FormatException(
        'La fuente estable de FFmpeg no publicó un SHA-256 verificable.',
      );
    }

    return ComponentReleaseInfo(
      sourceReleaseTag: version,
      releaseChannel: _channels[ComponentType.ffmpeg]!,
      assetName: _assetNames[ComponentType.ffmpeg]!,
      downloadUrl: _ffmpegReleaseDownloadUrl,
      sha256: checksum.toLowerCase(),
      sizeBytes: 0,
    );
  }

  Future<String?> _fetchPublishedChecksum(
    String assetName,
    List<Map<String, dynamic>> assets,
  ) async {
    final candidates = <String>['$assetName.sha256sum', 'SHA2-256SUMS'];
    for (final candidate in candidates) {
      final checksumAsset = assets.cast<Map<String, dynamic>?>().firstWhere(
        (item) => item?['name'] == candidate,
        orElse: () => null,
      );
      final url = checksumAsset?['browser_download_url'];
      if (url is! String) continue;
      final response = await httpClient
          .get(
            Uri.parse(url),
            headers: {'User-Agent': _githubHeaders['User-Agent']!},
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) continue;
      for (final line in const LineSplitter().convert(response.body)) {
        if (candidate != 'SHA2-256SUMS' || line.contains(assetName)) {
          final match = RegExp(r'\b([a-fA-F0-9]{64})\b').firstMatch(line);
          if (match != null) return 'sha256:${match.group(1)!.toLowerCase()}';
        }
      }
    }
    return null;
  }

  Future<ComponentReleaseInfo> _fetchFfmpegMirror({String? version}) async {
    final endpoint = version == null ? 'latest' : 'tags/$version';
    final response = await httpClient
        .get(
          Uri.parse(
            'https://api.github.com/repos/GyanD/codexffmpeg/releases/$endpoint',
          ),
          headers: _githubHeaders,
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw HttpException('FFmpeg mirror metadata HTTP ${response.statusCode}');
    }
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final tag = json['tag_name']?.toString() ?? '';
    if (!RegExp(r'^\d+\.\d+(?:\.\d+)?$').hasMatch(tag) ||
        json['prerelease'] == true ||
        json['draft'] == true ||
        (version != null && tag != version)) {
      throw const FormatException(
        'FFmpeg mirror is not the requested stable release',
      );
    }
    final assets = (json['assets'] as List).cast<Map<String, dynamic>>();
    final asset = assets.firstWhere(
      (asset) => asset['name'] == 'ffmpeg-$tag-essentials_build.zip',
    );
    final digest = asset['digest']?.toString() ?? '';
    if (!RegExp(r'^sha256:[a-fA-F0-9]{64}$').hasMatch(digest)) {
      throw const FormatException('FFmpeg mirror has no verifiable SHA-256');
    }
    return ComponentReleaseInfo(
      sourceReleaseTag: tag,
      releaseChannel: 'stable',
      assetName: asset['name'] as String,
      downloadUrl: asset['browser_download_url'] as String,
      sha256: digest.substring(7).toLowerCase(),
      sizeBytes: (asset['size'] as num?)?.toInt() ?? 0,
    );
  }

  Future<void> _downloadFfmpeg(
    ComponentReleaseInfo release,
    void Function(double, int, int)? onProgress,
  ) async {
    final directory = Directory(
      p.join(componentManager.basePath, '.downloads'),
    );
    await directory.create(recursive: true);
    final file = File(p.join(directory.path, 'ffmpeg-${release.sha256}.part'));
    await ResumableDownload(httpClient).download(
      file: file,
      url: release.downloadUrl,
      expectedSha256: release.sha256,
      isCancelled: () => _closed,
      resolveMirror: () async {
        final mirror = await _fetchFfmpegMirror(
          version: release.sourceReleaseTag,
        );
        if (mirror.sha256 != release.sha256) {
          throw const FormatException(
            'FFmpeg mirror checksum differs from the source',
          );
        }
        return mirror.downloadUrl;
      },
      onProgress: onProgress,
    );
    if (_closed) throw StateError('Component download closed');
    await componentManager.installDownloadedFile(
      type: ComponentType.ffmpeg,
      downloadFile: file,
      isArchive: true,
      expectedSha256: release.sha256,
      sourceReleaseTag: release.sourceReleaseTag,
      releaseChannel: release.releaseChannel,
      assetName: release.assetName,
    );
    // Retain complete/partial downloads on network or installation failure.
    // Only remove our hash-keyed FFmpeg cache after a successful installation.
    try {
      await for (final entry in directory.list()) {
        if (entry is File &&
            RegExp(r'^ffmpeg-[a-f0-9]{64}\.part$')
                .hasMatch(p.basename(entry.path))) {
          await entry.delete();
        }
      }
    } catch (error, stackTrace) {
      AppDiagnostics.record(
        'components.download_cleanup_failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> downloadAndInstall({
    required ComponentType type,
    void Function(double progress, int downloaded, int total)? onProgress,
    List<int>? preloadedBytes,
    String? expectedSha256,
  }) => _serialize(type, () async {
    if (preloadedBytes != null) {
      final hash = expectedSha256 ?? sha256.convert(preloadedBytes).toString();
      final assetName = _assetNames[type]!;
      if (assetName.endsWith('.zip')) {
        await componentManager.installArchiveComponent(
          type: type,
          zipBytes: preloadedBytes,
          expectedSha256: hash,
          version: 'test',
          sourceReleaseTag: 'test',
          releaseChannel: _channels[type],
          assetName: assetName,
        );
      } else {
        await componentManager.installSingleFileComponent(
          type: type,
          binaryName: assetName,
          bytes: preloadedBytes,
          expectedSha256: hash,
          version: 'test',
          sourceReleaseTag: 'test',
          releaseChannel: _channels[type],
          assetName: assetName,
        );
      }
      return;
    }

    final release = await fetchLatestRelease(type, forceRefresh: true);
    if (type == ComponentType.ffmpeg) {
      await _downloadFfmpeg(release, onProgress);
      return;
    }
    final tempDirectory = Directory(
      p.join(componentManager.basePath, '.downloads'),
    );
    await tempDirectory.create(recursive: true);
    final tempFile = File(
      p.join(
        tempDirectory.path,
        '${type.name}-${DateTime.now().microsecondsSinceEpoch}.part',
      ),
    );
    try {
      final request = http.Request('GET', Uri.parse(release.downloadUrl));
      request.headers['User-Agent'] = _githubHeaders['User-Agent']!;
      final response = await httpClient
          .send(request)
          .timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) {
        throw HttpException(
          'Error al descargar ${type.name}: HTTP ${response.statusCode}.',
        );
      }
      final total = response.contentLength ?? release.sizeBytes;
      var downloaded = 0;
      final sink = tempFile.openWrite();
      try {
        await for (final chunk in response.stream.timeout(
          const Duration(seconds: 30),
        )) {
          sink.add(chunk);
          downloaded += chunk.length;
          if (total > 0) {
            onProgress?.call(
              (downloaded / total).clamp(0, 1),
              downloaded,
              total,
            );
          }
        }
        await sink.flush();
      } finally {
        await sink.close();
      }
      await componentManager.installDownloadedFile(
        type: type,
        downloadFile: tempFile,
        isArchive: release.isArchive,
        expectedSha256: release.sha256,
        sourceReleaseTag: release.sourceReleaseTag,
        releaseChannel: release.releaseChannel,
        assetName: release.assetName,
      );
      onProgress?.call(1, downloaded, total);
    } finally {
      if (await tempFile.exists()) await tempFile.delete();
      if (await tempDirectory.exists() &&
          (await tempDirectory.list().isEmpty)) {
        await tempDirectory.delete();
      }
    }
  });

  void close() {
    _closed = true;
    if (_ownsHttpClient) httpClient.close();
  }
}
