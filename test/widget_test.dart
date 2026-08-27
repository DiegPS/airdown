import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:airdown/core/components/component_manager.dart';
import 'package:airdown/core/components/component_models.dart';
import 'package:airdown/core/components/process_runner.dart';
import 'package:airdown/core/downloader/download_queue_service.dart';
import 'package:airdown/core/downloader/extractor_provider.dart';
import 'package:airdown/main.dart';
import 'package:airdown/state/settings_cubit.dart';

class MockComponentManager extends Mock implements ComponentManager {}

class MockExtractorProvider extends Mock implements ExtractorProvider {}

class MockDownloadQueueService extends Mock implements DownloadQueueService {}

void main() {
  setUpAll(() {
    registerFallbackValue(ComponentType.ytDlp);
  });

  testWidgets('AirDownApp smoke test', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final mockComp = MockComponentManager();
    final mockExt = MockExtractorProvider();
    final mockQueue = MockDownloadQueueService();

    when(() => mockComp.isComponentInstalled(any()))
        .thenAnswer((_) async => false);
    when(() => mockComp.getInstalledVersion(any()))
        .thenAnswer((_) async => null);
    when(
      () => mockComp.getExecutablePath(
        any(),
        binaryName: any(named: 'binaryName'),
      ),
    ).thenReturn('C:/ffmpeg.exe');
    when(() => mockQueue.jobsStream).thenAnswer((_) => const Stream.empty());
    when(() => mockQueue.persistenceErrors)
        .thenAnswer((_) => const Stream.empty());
    when(() => mockQueue.jobs).thenReturn([]);
    when(() => mockExt.cancelInspection()).thenAnswer((_) async {});
    when(() => mockComp.processRunner).thenReturn(const SystemProcessRunner());

    await tester.pumpWidget(
      AirDownApp(
        componentManager: mockComp,
        extractorProvider: mockExt,
        queueService: mockQueue,
        initialDownloadDir: 'C:/Downloads',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('AirDown'), findsWidgets);
    expect(find.text('Descargas'), findsWidgets);
    expect(find.text('Cola'), findsWidgets);
    expect(find.text('Componentes'), findsWidgets);
    expect(find.text('Prepara AirDown'), findsOneWidget);
    expect(find.text('Instalar motores recomendados'), findsOneWidget);
    expect(find.bySemanticsLabel('Descargas'), findsOneWidget);
    expect(tester, meetsGuideline(textContrastGuideline));
    expect(tester, meetsGuideline(labeledTapTargetGuideline));

    await tester.tap(find.text('Cola').first);
    await tester.pumpAndSettle();
    expect(find.text('Ir a Descargas'), findsOneWidget);
    await tester.tap(find.text('Ir a Descargas'));
    await tester.pumpAndSettle();
    expect(find.text('Descargas ultrarrápidas'), findsOneWidget);
  });

  testWidgets('minimum Windows layout stays overflow-free in English', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(980, 640);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.25;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });

    final mockComp = MockComponentManager();
    final mockExt = MockExtractorProvider();
    final mockQueue = MockDownloadQueueService();
    when(() => mockComp.isComponentInstalled(any()))
        .thenAnswer((_) async => false);
    when(() => mockComp.getInstalledVersion(any()))
        .thenAnswer((_) async => null);
    when(
      () => mockComp.getExecutablePath(
        any(),
        binaryName: any(named: 'binaryName'),
      ),
    ).thenReturn('C:/ffmpeg.exe');
    when(() => mockQueue.jobsStream).thenAnswer((_) => const Stream.empty());
    when(() => mockQueue.persistenceErrors)
        .thenAnswer((_) => const Stream.empty());
    when(() => mockQueue.jobs).thenReturn([]);
    when(() => mockExt.cancelInspection()).thenAnswer((_) async {});
    when(() => mockComp.processRunner).thenReturn(const SystemProcessRunner());

    await tester.pumpWidget(
      AirDownApp(
        componentManager: mockComp,
        extractorProvider: mockExt,
        queueService: mockQueue,
        initialDownloadDir: 'C:/Downloads',
        initialSettings: const SettingsState(
          downloadDirectory: 'C:/Downloads',
          language: AppLanguage.en,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Set up AirDown'), findsOneWidget);

    for (final destination in ['Queue', 'Tools', 'Components']) {
      await tester.tap(find.text(destination).first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: destination);
    }
  });
}
