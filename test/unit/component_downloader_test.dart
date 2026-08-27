import 'dart:convert';
import 'dart:io';

import 'package:airdown/core/components/component_downloader.dart';
import 'package:airdown/core/components/component_manager.dart';
import 'package:airdown/core/components/component_models.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class RecordingComponentManager extends ComponentManager {
  RecordingComponentManager({required super.basePath});

  List<int>? installedBytes;
  bool failInstallation = false;

  @override
  Future<InstallationResult> installDownloadedFile({
    required ComponentType type,
    required File downloadFile,
    required bool isArchive,
    required String expectedSha256,
    required String sourceReleaseTag,
    required String releaseChannel,
    required String assetName,
  }) async {
    if (failInstallation) throw StateError('installation temporarily blocked');
    installedBytes = await downloadFile.readAsBytes();
    expect(sha256.convert(installedBytes!).toString(), expectedSha256);
    expect(type, ComponentType.ffmpeg);
    expect(releaseChannel, 'stable');
    return InstallationResult(success: true, version: sourceReleaseTag);
  }
}

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('airdown_downloader_test_');
  });

  tearDown(() async {
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  final bytes = List<int>.generate(100, (index) => index);
  final digest = sha256.convert(bytes).toString();
  http.Response mirror({
    String tag = '9.0.1',
    String? checksum,
  }) => http.Response(
    jsonEncode({
      'tag_name': tag,
      'prerelease': false,
      'draft': false,
      'assets': [
        {
          'name': 'ffmpeg-$tag-essentials_build.zip',
          'browser_download_url':
              'https://github.com/GyanD/codexffmpeg/releases/download/$tag/ffmpeg-$tag-essentials_build.zip',
          'digest': 'sha256:${checksum ?? digest}',
          'size': bytes.length,
        },
      ],
    }),
    200,
  );

  test('uses publisher stable metadata if Gyan is unavailable', () async {
    final downloader = ComponentDownloader(
      componentManager: ComponentManager(basePath: tempDir.path),
      httpClient: MockClient(
        (request) async => request.url.host == 'api.github.com'
            ? mirror()
            : http.Response('', 503),
      ),
    );
    final release = await downloader.fetchLatestRelease(ComponentType.ffmpeg);
    expect(release.sourceReleaseTag, '9.0.1');
    expect(release.sha256, digest);
    expect(release.downloadUrl, contains('/GyanD/codexffmpeg/'));
  });

  test('never substitutes a nightly build for the stable channel', () async {
    final downloader = ComponentDownloader(
      componentManager: ComponentManager(basePath: tempDir.path),
      httpClient: MockClient(
        (request) async => request.url.host == 'api.github.com'
            ? mirror(tag: '2026-08-27-git')
            : http.Response('', 503),
      ),
    );
    await expectLater(
      downloader.fetchLatestRelease(ComponentType.ffmpeg),
      throwsFormatException,
    );
  });

  test(
    'resumes from publisher mirror and cleans only its cache on success',
    () async {
      final cache = Directory('${tempDir.path}/.downloads');
      await cache.create();
      final partial = File('${cache.path}/ffmpeg-$digest.part');
      await partial.writeAsBytes(bytes.sublist(0, 40));
      final unrelated = File('${cache.path}/keep.txt');
      await unrelated.writeAsString('unrelated');
      final manager = RecordingComponentManager(basePath: tempDir.path);
      var primaryCalls = 0;
      final downloader = ComponentDownloader(
        componentManager: manager,
        httpClient: MockClient((request) async {
          if (request.url.path.endsWith('.ver')) {
            return http.Response('9.0.1', 200);
          }
          if (request.url.path.endsWith('.sha256')) {
            return http.Response(digest, 200);
          }
          if (request.url.host == 'api.github.com') {
            expect(request.url.path, endsWith('/tags/9.0.1'));
            return mirror();
          }
          if (request.url.host == 'www.gyan.dev') {
            primaryCalls++;
            return http.Response('', 503);
          }
          expect(request.headers['range'], 'bytes=40-');
          return http.Response.bytes(
            bytes.sublist(40),
            206,
            headers: {'content-range': 'bytes 40-99/100'},
          );
        }),
      );
      await downloader.downloadAndInstall(type: ComponentType.ffmpeg);
      expect(primaryCalls, 2);
      expect(manager.installedBytes, bytes);
      expect(await partial.exists(), isFalse);
      expect(await unrelated.exists(), isTrue);
    },
  );

  test('refuses mirror content with a different published checksum', () async {
    final cache = Directory('${tempDir.path}/.downloads');
    await cache.create();
    final partial = File('${cache.path}/ffmpeg-$digest.part');
    await partial.writeAsBytes(bytes.sublist(0, 40));
    final manager = RecordingComponentManager(basePath: tempDir.path);
    final downloader = ComponentDownloader(
      componentManager: manager,
      httpClient: MockClient((request) async {
        if (request.url.path.endsWith('.ver')) {
          return http.Response('9.0.1', 200);
        }
        if (request.url.path.endsWith('.sha256')) {
          return http.Response(digest, 200);
        }
        if (request.url.host == 'api.github.com') {
          return mirror(checksum: List.filled(64, 'a').join());
        }
        expect(request.url.host, 'www.gyan.dev');
        return http.Response('', 503);
      }),
    );
    await expectLater(
      downloader.downloadAndInstall(type: ComponentType.ffmpeg),
      throwsFormatException,
    );
    expect(manager.installedBytes, isNull);
    expect(await partial.length(), 40);
  });

  test(
    'retries installation without downloading a verified archive again',
    () async {
      final manager = RecordingComponentManager(basePath: tempDir.path)
        ..failInstallation = true;
      var archiveCalls = 0;
      ComponentDownloader downloader() => ComponentDownloader(
        componentManager: manager,
        httpClient: MockClient((request) async {
          if (request.url.path.endsWith('.ver')) {
            return http.Response('9.0.1', 200);
          }
          if (request.url.path.endsWith('.sha256')) {
            return http.Response(digest, 200);
          }
          archiveCalls++;
          return http.Response.bytes(bytes, 200);
        }),
      );
      await expectLater(
        downloader().downloadAndInstall(type: ComponentType.ffmpeg),
        throwsStateError,
      );
      manager.failInstallation = false;
      await downloader().downloadAndInstall(type: ComponentType.ffmpeg);
      expect(archiveCalls, 1);
      expect(manager.installedBytes, bytes);
    },
  );

  test(
    'resolves the stable FFmpeg release and its published SHA-256',
    () async {
      final digest = List.filled(64, 'a').join();
      final client = MockClient((request) async {
        expect(request.headers['user-agent'], isNotEmpty);
        if (request.url.path.endsWith('.ver')) {
          return http.Response('9.0.1\n', 200);
        }
        if (request.url.path.endsWith('.sha256')) {
          return http.Response('$digest\n', 200);
        }
        return http.Response('not found', 404);
      });
      final downloader = ComponentDownloader(
        componentManager: ComponentManager(basePath: tempDir.path),
        httpClient: client,
      );

      final release = await downloader.fetchLatestRelease(ComponentType.ffmpeg);

      expect(release.sourceReleaseTag, '9.0.1');
      expect(release.releaseChannel, 'stable');
      expect(release.assetName, 'ffmpeg-release-essentials.zip');
      expect(
        release.downloadUrl,
        'https://www.gyan.dev/ffmpeg/builds/ffmpeg-release-essentials.zip',
      );
      expect(release.sha256, digest);
      expect(release.isArchive, isTrue);
    },
  );

  test(
    'falls back to the checksum asset published in the same release',
    () async {
      final digest = List.filled(64, 'b').join();
      final client = MockClient((request) async {
        if (request.url.path.endsWith('SHA2-256SUMS')) {
          return http.Response('$digest  yt-dlp.exe\n', 200);
        }
        return http.Response(
          jsonEncode({
            'tag_name': '2026.08.19',
            'assets': [
              {
                'name': 'yt-dlp.exe',
                'browser_download_url': 'https://example.test/yt-dlp.exe',
                'size': 1234,
              },
              {
                'name': 'SHA2-256SUMS',
                'browser_download_url': 'https://example.test/SHA2-256SUMS',
              },
            ],
          }),
          200,
        );
      });
      final downloader = ComponentDownloader(
        componentManager: ComponentManager(basePath: tempDir.path),
        httpClient: client,
      );

      final release = await downloader.fetchLatestRelease(ComponentType.ytDlp);

      expect(release.sha256, digest);
      expect(release.sourceReleaseTag, '2026.08.19');
    },
  );
}
