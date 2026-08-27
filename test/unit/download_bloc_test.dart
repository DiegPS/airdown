import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:airdown/core/components/component_manager.dart';
import 'package:airdown/core/components/component_models.dart';
import 'package:airdown/core/downloader/download_job.dart';
import 'package:airdown/core/downloader/download_queue_service.dart';
import 'package:airdown/core/downloader/extractor_provider.dart';
import 'package:airdown/core/downloader/media_info.dart';
import 'package:airdown/core/downloader/preset_engine.dart';
import 'package:airdown/state/download_cubit.dart';

class MockExtractorProvider extends Mock implements ExtractorProvider {}

class MockComponentManager extends Mock implements ComponentManager {}

class MockDownloadQueueService extends Mock implements DownloadQueueService {}

class FakeDownloadJob extends Fake implements DownloadJob {}

void main() {
  setUpAll(() {
    registerFallbackValue(FakeDownloadJob());
  });

  late MockExtractorProvider mockExtractor;
  late MockComponentManager mockManager;
  late MockDownloadQueueService mockQueueService;
  late StreamController<List<DownloadJob>> jobsStreamController;
  late DownloadCubit downloadCubit;

  setUp(() {
    mockExtractor = MockExtractorProvider();
    mockManager = MockComponentManager();
    mockQueueService = MockDownloadQueueService();
    jobsStreamController = StreamController<List<DownloadJob>>.broadcast();

    when(() => mockQueueService.jobsStream)
        .thenAnswer((_) => jobsStreamController.stream);
    when(() => mockQueueService.persistenceErrors)
        .thenAnswer((_) => const Stream.empty());
    when(() => mockQueueService.jobs).thenReturn([]);
    when(() => mockManager.checkMissingRequirements(any()))
        .thenAnswer((_) async => []);
    when(() => mockExtractor.cancelInspection()).thenAnswer((_) async {});

    downloadCubit = DownloadCubit(
      extractorProvider: mockExtractor,
      componentManager: mockManager,
      queueService: mockQueueService,
    );
  });

  tearDown(() {
    jobsStreamController.close();
    downloadCubit.close();
  });

  group('DownloadCubit', () {
    test(
      'inspectUrl requests yt-dlp installation before fetching metadata',
      () async {
        when(() => mockManager.checkMissingRequirements(any()))
            .thenAnswer((_) async => [ComponentType.ytDlp]);

        await downloadCubit.inspectUrl('https://youtube.com/watch?v=fresh');

        expect(downloadCubit.state.pendingInspectionPrompt, isNotNull);
        expect(downloadCubit.state.pendingInspectionPrompt?.missingComponents, [
          ComponentType.ytDlp,
        ]);
        verifyNever(() => mockExtractor.fetchMediaInfo(any()));
      },
    );

    test(
      'inspectUrl successfully fetches and updates inspectedMedia',
      () async {
        const sampleMedia = MediaInfo(
          id: 'vid1',
          title: 'Video Title',
          url: 'https://youtube.com/watch?v=vid1',
        );

        when(
          () =>
              mockExtractor.fetchMediaInfo('https://youtube.com/watch?v=vid1'),
        ).thenAnswer((_) async => sampleMedia);

        await downloadCubit.inspectUrl('https://youtube.com/watch?v=vid1');

        expect(downloadCubit.state.inspectedMedia, equals(sampleMedia));
        expect(downloadCubit.state.isInspecting, isFalse);
        expect(downloadCubit.state.inspectError, isNull);
      },
    );

    test('cancelInspection ignores a late metadata result', () async {
      final result = Completer<MediaInfo>();
      when(() => mockExtractor.fetchMediaInfo(any()))
          .thenAnswer((_) => result.future);

      final inspection = downloadCubit.inspectUrl('https://example.com/slow');
      await Future<void>.delayed(Duration.zero);
      expect(downloadCubit.state.isInspecting, isTrue);

      await downloadCubit.cancelInspection();
      result.complete(
        const MediaInfo(
          id: 'late',
          title: 'Late result',
          url: 'https://example.com/slow',
        ),
      );
      await inspection;

      expect(downloadCubit.state.isInspecting, isFalse);
      expect(downloadCubit.state.inspectedMedia, isNull);
      verify(() => mockExtractor.cancelInspection()).called(1);
    });

    test('startDownload prompts capability installation when FFmpeg is missing for 1080p', () async {
      const sampleMedia = MediaInfo(
        id: 'vid1',
        title: 'Video Title',
        url: 'https://youtube.com/watch?v=vid1',
      );

      when(() => mockManager.checkMissingRequirements(any()))
          .thenAnswer((_) async => [ComponentType.ffmpeg]);

      final enqueued = await downloadCubit.requestDownload(
        mediaInfo: sampleMedia,
        preset: Preset.videoCompatibility1080p,
        outputDir: 'C:/Downloads',
      );

      expect(downloadCubit.state.pendingCapabilityPrompt, isNotNull);
      expect(enqueued, isFalse);
      expect(
        downloadCubit.state.pendingCapabilityPrompt?.missingComponents,
        equals([ComponentType.ffmpeg]),
      );
    });

    test(
      'startDownload directly enqueues job when all requirements are met',
      () async {
        const sampleMedia = MediaInfo(
          id: 'vid1',
          title: 'Video Title',
          url: 'https://youtube.com/watch?v=vid1',
        );

        when(() => mockManager.checkMissingRequirements(any()))
            .thenAnswer((_) async => []);

        when(() => mockQueueService.addJob(any())).thenReturn(null);

        final enqueued = await downloadCubit.requestDownload(
          mediaInfo: sampleMedia,
          preset: Preset.videoCompatibility1080p,
          outputDir: 'C:/Downloads',
        );

        expect(downloadCubit.state.pendingCapabilityPrompt, isNull);
        expect(enqueued, isTrue);
        verify(() => mockQueueService.addJob(any())).called(1);
      },
    );

    test(
      'ignores a second download request while the first is resolving',
      () async {
        const sampleMedia = MediaInfo(
          id: 'double-click',
          title: 'Only once',
          url: 'https://example.com/only-once',
        );
        final requirements = Completer<List<ComponentType>>();
        when(() => mockManager.checkMissingRequirements(any()))
            .thenAnswer((_) => requirements.future);
        when(() => mockQueueService.addJob(any())).thenReturn(null);

        final first = downloadCubit.requestDownload(
          mediaInfo: sampleMedia,
          preset: Preset.videoCompatibility720p,
          outputDir: 'C:/Downloads',
        );
        await Future<void>.delayed(Duration.zero);
        final second = downloadCubit.requestDownload(
          mediaInfo: sampleMedia,
          preset: Preset.videoCompatibility720p,
          outputDir: 'C:/Downloads',
        );
        requirements.complete([]);

        expect(await first, isTrue);
        expect(await second, isFalse);
        verify(() => mockQueueService.addJob(any())).called(1);
      },
    );

    test('adds a selected playlist atomically as one queue batch', () async {
      when(() => mockQueueService.addPlaylistJobs(any())).thenReturn(null);
      const playlist = MediaInfo(
        id: 'batch',
        title: 'Batch playlist',
        url: 'https://example.com/playlist',
        isPlaylist: true,
        playlistEntries: [
          PlaylistEntry(id: 'one', title: 'Same title'),
          PlaylistEntry(id: 'two', title: 'Same title'),
        ],
      );

      final result = await downloadCubit.requestPlaylistDownload(
        mediaInfo: playlist,
        selectedEntries: playlist.playlistEntries!,
        preset: Preset.videoCompatibility720p,
        outputDir: 'C:/Downloads',
      );

      final jobs =
          verify(() => mockQueueService.addPlaylistJobs(captureAny()))
                  .captured
                  .single
              as List<DownloadJob>;
      expect(result, isTrue);
      expect(jobs, hasLength(2));
      expect(jobs.map((job) => job.outputPath).toSet(), hasLength(2));
      verifyNever(() => mockQueueService.addJob(any()));
    });

    test(
      'concatenated playlist creates one job with selected indices',
      () async {
        when(() => mockQueueService.addJob(any())).thenReturn(null);
        const playlist = MediaInfo(
          id: 'playlist',
          title: 'My playlist',
          url: 'https://youtube.com/playlist?list=abc',
          isPlaylist: true,
          playlistEntries: [
            PlaylistEntry(id: 'a', title: 'A'),
            PlaylistEntry(id: 'b', title: 'B'),
            PlaylistEntry(id: 'c', title: 'C'),
            PlaylistEntry(id: 'd', title: 'D'),
            PlaylistEntry(id: 'e', title: 'E'),
          ],
        );

        final result = await downloadCubit.requestPlaylistDownload(
          mediaInfo: playlist,
          selectedEntries: [
            playlist.playlistEntries![1],
            playlist.playlistEntries![4],
          ],
          preset: Preset.videoCompatibility1080p,
          outputDir: 'C:/Downloads',
          concatPlaylist: true,
        );

        final captured =
            verify(() => mockQueueService.addJob(captureAny())).captured.single
                as DownloadJob;
        expect(result, isTrue);
        expect(captured.concatPlaylist, isTrue);
        expect(captured.playlistItems, '2,5');
        verifyNever(() => mockQueueService.addPlaylistJobs(any()));
      },
    );

    test('sanitizes reserved Windows names and avoids overwriting', () async {
      final directory = await Directory.systemTemp.createTemp('airdown_name_');
      addTearDown(() => directory.delete(recursive: true));
      final existing = File(
        '${directory.path}${Platform.pathSeparator}_CON.mp4',
      );
      await existing.writeAsString('existing');
      when(() => mockQueueService.addJob(any())).thenReturn(null);

      await downloadCubit.requestDownload(
        mediaInfo: const MediaInfo(
          id: 'reserved',
          title: 'CON',
          url: 'https://example.com/video',
        ),
        preset: Preset.videoCompatibility1080p,
        outputDir: directory.path,
      );

      final captured =
          verify(() => mockQueueService.addJob(captureAny())).captured.single
              as DownloadJob;
      expect(captured.outputPath, endsWith('_CON (2).%(ext)s'));
    });

    test(
      'passes quick recipe metadata and artwork options into the job',
      () async {
        when(() => mockQueueService.addJob(any())).thenReturn(null);

        await downloadCubit.requestDownload(
          mediaInfo: const MediaInfo(
            id: 'recipe',
            title: 'Recipe',
            url: 'https://example.com/recipe',
          ),
          preset: Preset.audioMp3,
          outputDir: 'C:/Downloads',
          embedMetadata: false,
          embedThumbnail: true,
        );

        final captured =
            verify(() => mockQueueService.addJob(captureAny())).captured.single
                as DownloadJob;
        expect(captured.embedMetadata, isFalse);
        expect(captured.embedThumbnail, isTrue);
      },
    );
  });
}
