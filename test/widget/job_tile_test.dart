import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_localizations.dart';

import 'package:airdown/core/downloader/download_job.dart';
import 'package:airdown/core/downloader/preset_engine.dart';
import 'package:airdown/ui/widgets/job_tile.dart';

void main() {
  group('JobTile Widget Tests', () {
    testWidgets('displays job information, speed, ETA, and progress bar', (
      tester,
    ) async {
      final job = DownloadJob(
        id: 'job_test_1',
        url: 'https://youtube.com/watch?v=1',
        title: 'Building Windows Apps with Flutter',
        channel: 'Flutter Team',
        status: DownloadStatus.downloading,
        progress: 0.65,
        speedBytesPerSec: 2.5 * 1024 * 1024,
        etaSeconds: 15,
        preset: Preset.videoCompatibility1080p,
        outputPath: 'C:/Downloads/video.mp4',
        createdAt: DateTime.now(),
      );

      bool pauseCalled = false;
      bool cancelCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: testLocalizationsDelegates,
          supportedLocales: testSupportedLocales,
          home: Scaffold(
            body: JobTile(
              job: job,
              onPause: () => pauseCalled = true,
              onResume: () {},
              onCancel: () => cancelCalled = true,
              onRetry: () {},
              onRemove: () {},
              onOpenFolder: () {},
            ),
          ),
        ),
      );

      expect(find.text('Building Windows Apps with Flutter'), findsOneWidget);
      expect(find.text('Flutter Team'), findsOneWidget);
      expect(find.text('65%'), findsOneWidget);
      expect(find.text('2.5 MB/s'), findsOneWidget);
      expect(find.text('Descargando'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.pause_rounded));
      expect(pauseCalled, isTrue);

      await tester.tap(find.byIcon(Icons.close_rounded));
      expect(cancelCalled, isTrue);
    });

    testWidgets('shows retry button when job failed with error message', (
      tester,
    ) async {
      final job = DownloadJob(
        id: 'job_test_err',
        url: 'https://youtube.com/watch?v=err',
        title: 'Failed Video',
        status: DownloadStatus.failed,
        error: 'Este video es privado',
        preset: Preset.videoCompatibility1080p,
        outputPath: 'C:/Downloads/video.mp4',
        createdAt: DateTime.now(),
      );

      bool retryCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: testLocalizationsDelegates,
          supportedLocales: testSupportedLocales,
          home: Scaffold(
            body: JobTile(
              job: job,
              onPause: () {},
              onResume: () {},
              onCancel: () {},
              onRetry: () => retryCalled = true,
              onRemove: () {},
              onOpenFolder: () {},
            ),
          ),
        ),
      );

      expect(find.text('Failed Video'), findsOneWidget);
      expect(find.text('Error: Este video es privado'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.refresh_rounded));
      expect(retryCalled, isTrue);
    });

    testWidgets('localizes coded download failures in English', (tester) async {
      final job = DownloadJob(
        id: 'localized_error',
        url: 'https://youtube.com/watch?v=private',
        title: 'Private video',
        status: DownloadStatus.failed,
        error: 'Este video es privado',
        errorCode: 'privateVideo',
        preset: Preset.videoCompatibility1080p,
        outputPath: 'C:/Downloads/video.mp4',
        createdAt: DateTime.now(),
      );

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: testLocalizationsDelegates,
          supportedLocales: testSupportedLocales,
          home: Scaffold(
            body: JobTile(
              job: job,
              onPause: () {},
              onResume: () {},
              onCancel: () {},
              onRetry: () {},
              onRemove: () {},
              onOpenFolder: () {},
            ),
          ),
        ),
      );

      expect(
        find.text('Error: This video is private or requires special access.'),
        findsOneWidget,
      );
      expect(find.textContaining('Este video'), findsNothing);
    });

    testWidgets(
      'shows open in tools button and folder button when job completed',
      (tester) async {
        final job = DownloadJob(
          id: 'job_test_done',
          url: 'https://youtube.com/watch?v=done',
          title: 'Completed Video',
          status: DownloadStatus.completed,
          preset: Preset.videoCompatibility1080p,
          outputPath: 'C:/Downloads/video.mp4',
          createdAt: DateTime.now(),
        );

        bool openToolsCalled = false;
        bool openFolderCalled = false;

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('es'),
            localizationsDelegates: testLocalizationsDelegates,
            supportedLocales: testSupportedLocales,
            home: Scaffold(
              body: JobTile(
                job: job,
                onPause: () {},
                onResume: () {},
                onCancel: () {},
                onRetry: () {},
                onRemove: () {},
                onOpenFolder: () => openFolderCalled = true,
                onOpenInTools: () => openToolsCalled = true,
              ),
            ),
          ),
        );

        expect(find.text('Completed Video'), findsOneWidget);
        expect(find.text('Completado'), findsOneWidget);
        expect(find.byIcon(Icons.auto_fix_high_rounded), findsOneWidget);
        expect(find.byIcon(Icons.folder_open_rounded), findsOneWidget);

        await tester.tap(find.byIcon(Icons.auto_fix_high_rounded));
        expect(openToolsCalled, isTrue);

        await tester.tap(find.byIcon(Icons.folder_open_rounded));
        expect(openFolderCalled, isTrue);
      },
    );
  });
}
