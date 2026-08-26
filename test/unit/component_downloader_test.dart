import 'dart:convert';
import 'dart:io';

import 'package:airdown/core/components/component_downloader.dart';
import 'package:airdown/core/components/component_manager.dart';
import 'package:airdown/core/components/component_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('airdown_downloader_test_');
  });

  tearDown(() async {
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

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
