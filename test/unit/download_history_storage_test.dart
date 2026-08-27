import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:airdown/core/downloader/download_history_storage.dart';
import 'package:airdown/core/downloader/download_job.dart';
import 'package:airdown/core/downloader/preset_engine.dart';

void main() {
  late Directory tempDir;
  late DownloadHistoryStorage storage;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('airdown_history_test_');
    storage = DownloadHistoryStorage(storageDirectoryPath: tempDir.path);
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('DownloadHistoryStorage', () {
    test('generates collision-resistant job identifiers', () {
      final ids = List.generate(5000, (_) => DownloadJobId.create()).toSet();

      expect(ids, hasLength(5000));
    });

    test('returns empty list when history.json does not exist', () async {
      final history = await storage.loadHistory();
      expect(history, isEmpty);
    });

    test('saves and recovers download jobs correctly', () async {
      final now = DateTime.now();
      final jobs = [
        DownloadJob(
          id: 'job_1',
          url: 'https://youtube.com/watch?v=1',
          title: 'Video 1',
          thumbnailUrl: 'https://img.com/1.jpg',
          channel: 'Channel 1',
          durationSeconds: 120,
          status: DownloadStatus.completed,
          progress: 1.0,
          preset: Preset.videoCompatibility1080p,
          outputPath: 'C:/Downloads/video1.mp4',
          outputPaths: const [
            'C:/Downloads/video1.mp4',
            'C:/Downloads/video1 - Chapters/001 - Intro.mp4',
          ],
          createdAt: now,
          embedSubtitles: true,
          sponsorblockRemove: true,
        ),
        DownloadJob(
          id: 'job_2',
          url: 'https://youtube.com/watch?v=2',
          title: 'Song 2',
          channel: 'Artist 2',
          durationSeconds: 240,
          status: DownloadStatus.paused,
          progress: 0.45,
          preset: Preset.audioMp3,
          outputPath: 'C:/Downloads/song2.mp3',
          createdAt: now,
        ),
      ];

      await storage.saveHistory(jobs);

      final loaded = await storage.loadHistory();
      expect(loaded.length, equals(2));

      expect(loaded[0].id, equals('job_1'));
      expect(loaded[0].title, equals('Video 1'));
      expect(loaded[0].status, equals(DownloadStatus.completed));
      expect(loaded[0].progress, equals(1.0));
      expect(loaded[0].preset, equals(Preset.videoCompatibility1080p));
      expect(loaded[0].embedSubtitles, isTrue);
      expect(loaded[0].sponsorblockRemove, isTrue);
      expect(loaded[0].outputPaths, hasLength(2));

      expect(loaded[1].id, equals('job_2'));
      expect(loaded[1].title, equals('Song 2'));
      expect(loaded[1].status, equals(DownloadStatus.paused));
      expect(loaded[1].preset, equals(Preset.audioMp3));
    });

    test(
      'recovers in-flight active or queued jobs as paused on reload',
      () async {
        final jobs = [
          DownloadJob(
            id: 'job_active',
            url: 'https://youtube.com/watch?v=active',
            title: 'In Flight Download',
            status: DownloadStatus.downloading,
            progress: 0.60,
            preset: Preset.videoBestQuality4K,
            outputPath: 'C:/Downloads/active.mp4',
            createdAt: DateTime.now(),
          ),
          DownloadJob(
            id: 'job_queued',
            url: 'https://youtube.com/watch?v=queued',
            title: 'Queued Download',
            status: DownloadStatus.queued,
            progress: 0.0,
            preset: Preset.videoCompatibility720p,
            outputPath: 'C:/Downloads/queued.mp4',
            createdAt: DateTime.now(),
          ),
        ];

        await storage.saveHistory(jobs);

        final loaded = await storage.loadHistory();
        expect(loaded.length, equals(2));
        expect(loaded[0].status, equals(DownloadStatus.paused));
        expect(loaded[0].progress, equals(0.60));
        expect(loaded[1].status, equals(DownloadStatus.paused));
      },
    );

    test(
      'gracefully handles corrupted JSON file by returning empty list',
      () async {
        final file = File('${tempDir.path}/history.json');
        await file.writeAsString('{ corrupted json syntax [[[ }}}');

        final loaded = await storage.loadHistory();
        expect(loaded, isEmpty);
      },
    );

    test('keeps an atomic backup of the previous valid history', () async {
      final first = DownloadJob(
        id: 'first',
        url: 'https://example.com/first',
        title: 'First',
        preset: Preset.videoCompatibility720p,
        outputPath: 'C:/Downloads/first.mp4',
        createdAt: DateTime.now(),
      );
      final second = DownloadJob(
        id: 'second',
        url: 'https://example.com/second',
        title: 'Second',
        preset: Preset.videoCompatibility720p,
        outputPath: 'C:/Downloads/second.mp4',
        createdAt: DateTime.now(),
      );

      await storage.saveHistory([first]);
      await storage.saveHistory([second]);

      expect(File('${tempDir.path}/history.json.bak').existsSync(), isTrue);
      await File('${tempDir.path}/history.json').writeAsString('{broken');
      final recovered = await storage.loadHistory();
      expect(recovered.single.id, 'first');
    });
  });
}
