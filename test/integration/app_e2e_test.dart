import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:airdown/core/components/component_manager.dart';
import 'package:airdown/core/components/component_models.dart';
import 'package:airdown/core/components/process_runner.dart';
import 'package:airdown/core/downloader/download_job.dart';
import 'package:airdown/core/downloader/download_queue_service.dart';
import 'package:airdown/core/downloader/extractor_provider.dart';
import 'package:airdown/core/downloader/media_info.dart';
import 'package:airdown/main.dart';
import 'package:airdown/ui/app.dart';

class MockComponentManager extends Mock implements ComponentManager {}

class MockExtractorProvider extends Mock implements ExtractorProvider {}

class FakeDownloadJob extends Fake implements DownloadJob {}

void main() {
  setUpAll(() {
    registerFallbackValue(FakeDownloadJob());
    registerFallbackValue(ComponentType.ytDlp);
  });

  late MockComponentManager mockComponentManager;
  late MockExtractorProvider mockExtractor;
  late DownloadQueueService realQueueService;

  setUp(() {
    mockComponentManager = MockComponentManager();
    mockExtractor = MockExtractorProvider();

    realQueueService = DownloadQueueService(
      extractorProvider: mockExtractor,
      maxConcurrentDownloads: 3,
      outputFileExists: (_) => true,
    );

    // Component manager stubs
    when(() => mockComponentManager.isComponentInstalled(any()))
        .thenAnswer((_) async => true);
    when(() => mockComponentManager.getInstalledVersion(any()))
        .thenAnswer((_) async => '2026.08.26');
    when(
      () => mockComponentManager.getExecutablePath(
        any(),
        binaryName: any(named: 'binaryName'),
      ),
    ).thenReturn('C:/AirDown/components/bin.exe');
    when(() => mockComponentManager.checkMissingRequirements(any()))
        .thenAnswer((_) async => []);
    when(() => mockExtractor.cancelInspection()).thenAnswer((_) async {});
    when(() => mockComponentManager.processRunner)
        .thenReturn(const SystemProcessRunner());
  });

  tearDown(() {
    realQueueService.dispose();
  });

  testWidgets(
    'Full AirDown E2E Flow: Inspect URL -> Select Preset -> Enqueue -> Download -> Complete -> View in Queue',
    (tester) async {
      // Provide a desktop size window
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      const sampleMedia = MediaInfo(
        id: 'e2e_video_1',
        title: 'Flutter Desktop Windows Masterclass',
        uploader: 'Google Developers',
        durationSeconds: 360,
        url: 'https://youtube.com/watch?v=e2e_video_1',
      );

      when(
        () => mockExtractor.fetchMediaInfo(
          'https://youtube.com/watch?v=e2e_video_1',
        ),
      ).thenAnswer((_) async => sampleMedia);

      final jobStreamController = StreamController<DownloadJob>.broadcast();
      when(
        () => mockExtractor.executeDownload(
          any(),
          ffmpegLocation: any(named: 'ffmpegLocation'),
          onProcessStarted: any(named: 'onProcessStarted'),
        ),
      ).thenAnswer((_) => jobStreamController.stream);

      // 1. Launch App
      await tester.pumpWidget(
        AirDownApp(
          componentManager: mockComponentManager,
          extractorProvider: mockExtractor,
          queueService: realQueueService,
          initialDownloadDir: 'C:/Downloads',
        ),
      );
      await tester.pumpAndSettle();

      // Verify initial home screen elements
      expect(find.text('AirDown'), findsWidgets);
      expect(
        find.text('Pega un enlace de video o playlist aquí...'),
        findsOneWidget,
      );
      expect(find.text('Recetas y Presets Rápidos'), findsOneWidget);

      // 2. Paste / Enter URL and submit
      await tester.enterText(
        find.byType(TextField),
        'https://youtube.com/watch?v=e2e_video_1',
      );
      await tester.tap(find.text('Inspeccionar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Verify Media Preview Card rendered
      expect(find.text('Flutter Desktop Windows Masterclass'), findsOneWidget);
      expect(find.text('Google Developers'), findsOneWidget);
      expect(find.text('Descargar Ahora'), findsOneWidget);

      // 3. Trigger Download
      await tester.tap(find.text('Descargar Ahora'));
      await tester.pumpAndSettle();

      // App should navigate to Queue
      expect(find.text('Cola de Descargas'), findsOneWidget);
      expect(find.text('Flutter Desktop Windows Masterclass'), findsOneWidget);

      // 4. Simulate download stream progress
      final currentJob = realQueueService.jobs.first;
      jobStreamController.add(
        currentJob.copyWith(
          status: DownloadStatus.downloading,
          progress: 0.5,
          speedBytesPerSec: 3.2 * 1024 * 1024,
          etaSeconds: 10,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('50%'), findsOneWidget);
      expect(find.text('3.2 MB/s'), findsOneWidget);

      // 5. Complete download
      jobStreamController.add(
        currentJob.copyWith(status: DownloadStatus.completed, progress: 1.0),
      );
      await tester.pumpAndSettle();

      expect(find.text('100%'), findsOneWidget);
      expect(find.text('Completado'), findsOneWidget);
      expect(find.byIcon(Icons.folder_open_rounded), findsOneWidget);

      // 6. Navigate to Herramientas tab
      await tester.tap(find.text('Herramientas'));
      await tester.pumpAndSettle();

      expect(find.text('Herramientas'), findsWidgets);
      expect(find.text('Remux Instantáneo'), findsOneWidget);

      // 7. Navigate to Settings / Components tab
      await tester.tap(find.text('Componentes'));
      await tester.pumpAndSettle();

      expect(
        find.text('Configuración y Herramientas Avanzadas'),
        findsOneWidget,
      );
      expect(find.textContaining('yt-dlp'), findsWidgets);
      expect(find.textContaining('FFmpeg'), findsWidgets);
      expect(find.textContaining('Deno'), findsWidgets);

      await jobStreamController.close();
    },
  );

  testWidgets('close guard includes an active link inspection', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());
    final inspection = Completer<MediaInfo>();
    when(() => mockExtractor.fetchMediaInfo('https://example.com/pending'))
        .thenAnswer((_) => inspection.future);

    await tester.pumpWidget(
      AirDownApp(
        componentManager: mockComponentManager,
        extractorProvider: mockExtractor,
        queueService: realQueueService,
        initialDownloadDir: 'C:/Downloads',
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField),
      'https://example.com/pending',
    );
    await tester.tap(find.text('Inspeccionar'));
    await tester.pump();

    final dynamic rootState = tester.state(find.byType(AirDownAppRoot));
    rootState.requestCloseForTesting();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Hay operaciones activas'), findsOneWidget);
    expect(find.textContaining('inspección de enlace'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Cancelar'),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    inspection.complete(
      const MediaInfo(
        id: 'pending',
        title: 'Pending',
        url: 'https://example.com/pending',
      ),
    );
    await tester.pumpAndSettle();
  });
}
