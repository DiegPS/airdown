import 'dart:async';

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
    when(() => mockQueueService.jobs).thenReturn([]);
    when(() => mockManager.checkMissingRequirements(any()))
        .thenAnswer((_) async => []);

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
  });
}
