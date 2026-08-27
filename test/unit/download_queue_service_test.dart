import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:airdown/core/downloader/download_history_storage.dart';
import 'package:airdown/core/downloader/download_job.dart';
import 'package:airdown/core/downloader/download_queue_service.dart';
import 'package:airdown/core/downloader/extractor_provider.dart';
import 'package:airdown/core/downloader/ffprobe_verifier.dart';
import 'package:airdown/core/downloader/preset_engine.dart';
import 'package:airdown/core/components/process_runner.dart';

class MockExtractorProvider extends Mock implements ExtractorProvider {}

class MockFfprobeVerifier extends Mock implements FfprobeVerifier {}

class MockProcess extends Mock implements Process {}

class MockProcessRunner extends Mock implements ProcessRunner {}

class FakeDownloadJob extends Fake implements DownloadJob {}

void main() {
  setUpAll(() {
    registerFallbackValue(FakeDownloadJob());
    registerFallbackValue(ProcessSignal.sigterm);
    registerFallbackValue(ProcessStartMode.normal);
  });

  late MockExtractorProvider mockExtractor;
  late MockFfprobeVerifier mockFfprobe;
  late DownloadQueueService queueService;

  setUp(() {
    mockExtractor = MockExtractorProvider();
    mockFfprobe = MockFfprobeVerifier();
    queueService = DownloadQueueService(
      extractorProvider: mockExtractor,
      ffprobeVerifier: mockFfprobe,
      maxConcurrentDownloads: 2,
      outputFileExists: (_) => true,
      processTerminator: (process, force) async {
        process.kill(force ? ProcessSignal.sigkill : ProcessSignal.sigterm);
      },
    );

    // Default ffprobe verification succeeds
    when(() => mockFfprobe.verifyFile(any())).thenAnswer(
      (_) async => const MediaVerificationResult(
        isValid: true,
        videoCodec: 'h264',
        audioCodec: 'aac',
        durationSeconds: 60.0,
      ),
    );
  });

  tearDown(() {
    queueService.dispose();
  });

  group('DownloadQueueService - Queue & Concurrency Management', () {
    test(
      'enforces concurrency limit and processes jobs in FIFO order',
      () async {
        final job1 = DownloadJob(
          id: '1',
          url: 'https://youtube.com/watch?v=1',
          title: 'Video 1',
          preset: Preset.videoCompatibility1080p,
          outputPath: 'C:/Downloads/1.mp4',
          createdAt: DateTime.now(),
        );

        final job2 = DownloadJob(
          id: '2',
          url: 'https://youtube.com/watch?v=2',
          title: 'Video 2',
          preset: Preset.videoCompatibility1080p,
          outputPath: 'C:/Downloads/2.mp4',
          createdAt: DateTime.now(),
        );

        final job3 = DownloadJob(
          id: '3',
          url: 'https://youtube.com/watch?v=3',
          title: 'Video 3',
          preset: Preset.videoCompatibility1080p,
          outputPath: 'C:/Downloads/3.mp4',
          createdAt: DateTime.now(),
        );

        final job1Controller = StreamController<DownloadJob>.broadcast();
        final job2Controller = StreamController<DownloadJob>.broadcast();
        final job3Controller = StreamController<DownloadJob>.broadcast();

        when(
          () => mockExtractor.executeDownload(
            any(),
            ffmpegLocation: any(named: 'ffmpegLocation'),
            onProcessStarted: any(named: 'onProcessStarted'),
          ),
        ).thenAnswer((inv) {
          final job = inv.positionalArguments[0] as DownloadJob;
          if (job.id == '1') return job1Controller.stream;
          if (job.id == '2') return job2Controller.stream;
          if (job.id == '3') return job3Controller.stream;
          return const Stream.empty();
        });

        queueService.addJob(job1);
        queueService.addJob(job2);
        queueService.addJob(job3);

        await Future.delayed(const Duration(milliseconds: 20));

        // With maxConcurrent = 2, job1 and job2 are active, job3 remains queued
        expect(queueService.activeJobsCount, equals(2));
        expect(queueService.getJob('3')?.status, equals(DownloadStatus.queued));

        // Complete job 1
        job1Controller.add(
          job1.copyWith(status: DownloadStatus.completed, progress: 1.0),
        );
        await job1Controller.close();
        await Future.delayed(const Duration(milliseconds: 30));

        // Now job 3 should have been picked up and started
        expect(
          queueService.getJob('1')?.status,
          equals(DownloadStatus.completed),
        );
        expect(
          queueService.getJob('3')?.status,
          isNot(equals(DownloadStatus.queued)),
        );

        // Clean up remaining streams
        job2Controller.add(
          job2.copyWith(status: DownloadStatus.completed, progress: 1.0),
        );
        await job2Controller.close();
        job3Controller.add(
          job3.copyWith(status: DownloadStatus.completed, progress: 1.0),
        );
        await job3Controller.close();
      },
    );

    test(
      'marks a job failed if the provider stream ends without a result',
      () async {
        final job = DownloadJob(
          id: 'unexpected_end',
          url: 'https://example.com/interrupted',
          title: 'Interrupted',
          preset: Preset.videoCompatibility720p,
          outputPath: 'C:/Downloads/interrupted.mp4',
          createdAt: DateTime.now(),
        );
        when(
          () => mockExtractor.executeDownload(
            any(),
            ffmpegLocation: any(named: 'ffmpegLocation'),
            onProcessStarted: any(named: 'onProcessStarted'),
          ),
        ).thenAnswer(
          (_) => Stream.value(
            job.copyWith(status: DownloadStatus.downloading, progress: 0.2),
          ),
        );

        queueService.addJob(job);
        await Future<void>.delayed(const Duration(milliseconds: 30));

        final result = queueService.getJob(job.id);
        expect(result?.status, DownloadStatus.failed);
        expect(result?.errorCode, 'downloadInterrupted');
      },
    );

    test('pausing and resuming job updates status correctly', () async {
      final job = DownloadJob(
        id: 'pause_test',
        url: 'https://youtube.com/watch?v=pause',
        title: 'Pause Video',
        preset: Preset.videoCompatibility1080p,
        outputPath: 'C:/Downloads/pause.mp4',
        createdAt: DateTime.now(),
      );

      when(
        () => mockExtractor.executeDownload(
          any(),
          ffmpegLocation: any(named: 'ffmpegLocation'),
          onProcessStarted: any(named: 'onProcessStarted'),
        ),
      ).thenAnswer((inv) {
        final j = inv.positionalArguments[0] as DownloadJob;
        final ctrl = StreamController<DownloadJob>();
        ctrl.add(j.copyWith(status: DownloadStatus.downloading, progress: 0.2));
        return ctrl.stream;
      });

      queueService.addJob(job);
      await Future.delayed(const Duration(milliseconds: 10));

      await queueService.pauseJob('pause_test');
      expect(
        queueService.getJob('pause_test')?.status,
        equals(DownloadStatus.paused),
      );

      queueService.resumeJob('pause_test');
      await Future.delayed(const Duration(milliseconds: 10));
      expect(
        queueService.getJob('pause_test')?.status,
        equals(DownloadStatus.downloading),
      );
    });

    test(
      'a paused job cannot be completed by an earlier verification callback',
      () async {
        final verification = Completer<MediaVerificationResult>();
        when(() => mockFfprobe.verifyFile(any()))
            .thenAnswer((_) => verification.future);
        final controller = StreamController<DownloadJob>();
        final job = DownloadJob(
          id: 'verification_pause',
          url: 'https://example.com/verification-pause',
          title: 'Verification pause',
          preset: Preset.videoCompatibility1080p,
          outputPath: 'C:/Downloads/verification-pause.mp4',
          createdAt: DateTime.now(),
        );
        when(
          () => mockExtractor.executeDownload(
            any(),
            ffmpegLocation: any(named: 'ffmpegLocation'),
            onProcessStarted: any(named: 'onProcessStarted'),
          ),
        ).thenAnswer((_) => controller.stream);

        queueService.addJob(job);
        controller.add(
          job.copyWith(status: DownloadStatus.completed, progress: 1),
        );
        final closeFuture = controller.close();
        await Future<void>.delayed(const Duration(milliseconds: 10));
        expect(queueService.getJob(job.id)?.status, DownloadStatus.verifying);

        await queueService.pauseJob(job.id);
        verification.complete(
          const MediaVerificationResult(
            isValid: true,
            videoCodec: 'h264',
            audioCodec: 'aac',
            durationSeconds: 60,
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));

        expect(queueService.getJob(job.id)?.status, DownloadStatus.paused);
        await closeFuture;
      },
    );

    test('automatically triggers self-healing on OutdatedExtractorException and retries job', () async {
      final job = DownloadJob(
        id: 'self_heal',
        url: 'https://youtube.com/watch?v=heal',
        title: 'Self Healing Video',
        preset: Preset.videoCompatibility1080p,
        outputPath: 'C:/Downloads/heal.mp4',
        createdAt: DateTime.now(),
      );

      int attempts = 0;
      bool selfHealingCalled = false;

      queueService.onOutdatedExtractorDetected = () async {
        selfHealingCalled = true;
      };

      when(
        () => mockExtractor.executeDownload(
          any(),
          ffmpegLocation: any(named: 'ffmpegLocation'),
          onProcessStarted: any(named: 'onProcessStarted'),
        ),
      ).thenAnswer((_) {
        attempts++;
        if (attempts == 1) {
          return Stream.value(
            job.copyWith(
              status: DownloadStatus.failed,
              error: 'nsig extraction failed: extractor desactualizado',
            ),
          );
        } else {
          return Stream.value(
            job.copyWith(status: DownloadStatus.completed, progress: 1.0),
          );
        }
      });

      queueService.addJob(job);
      await Future.delayed(const Duration(milliseconds: 60));

      expect(selfHealingCalled, isTrue);
      expect(attempts, equals(2));
      expect(
        queueService.getJob('self_heal')?.status,
        equals(DownloadStatus.completed),
      );
    });

    test('stops automatic repair after a single retry', () async {
      final job = DownloadJob(
        id: 'repair_limit',
        url: 'https://youtube.com/watch?v=repair-limit',
        title: 'Repair limit',
        preset: Preset.videoCompatibility1080p,
        outputPath: 'C:/Downloads/repair-limit.mp4',
        createdAt: DateTime.now(),
      );
      var executions = 0;
      var repairs = 0;
      queueService.onOutdatedExtractorDetected = () async {
        repairs++;
      };
      when(
        () => mockExtractor.executeDownload(
          any(),
          ffmpegLocation: any(named: 'ffmpegLocation'),
          onProcessStarted: any(named: 'onProcessStarted'),
        ),
      ).thenAnswer((invocation) {
        executions++;
        final current = invocation.positionalArguments.first as DownloadJob;
        return Stream.value(
          current.copyWith(
            status: DownloadStatus.failed,
            error: 'nsig extraction failed',
          ),
        );
      });

      queueService.addJob(job);
      await Future<void>.delayed(const Duration(milliseconds: 80));

      expect(repairs, 1);
      expect(executions, 2);
      expect(queueService.getJob(job.id)?.status, DownloadStatus.failed);
      expect(queueService.getJob(job.id)?.extractorRepairAttempts, 1);
    });

    test('increasing concurrency immediately starts queued jobs', () async {
      final controllers = <String, StreamController<DownloadJob>>{};
      when(
        () => mockExtractor.executeDownload(
          any(),
          ffmpegLocation: any(named: 'ffmpegLocation'),
          onProcessStarted: any(named: 'onProcessStarted'),
        ),
      ).thenAnswer((invocation) {
        final job = invocation.positionalArguments.first as DownloadJob;
        return (controllers[job.id] ??= StreamController<DownloadJob>()).stream;
      });
      queueService.setMaxConcurrentDownloads(1);
      for (var index = 0; index < 3; index++) {
        queueService.addJob(
          DownloadJob(
            id: 'dynamic_$index',
            url: 'https://example.com/$index',
            title: 'Dynamic $index',
            preset: Preset.videoCompatibility720p,
            outputPath: 'C:/Downloads/dynamic_$index.mp4',
            createdAt: DateTime.now(),
          ),
        );
      }

      expect(queueService.activeJobsCount, 1);
      queueService.setMaxConcurrentDownloads(3);
      expect(queueService.activeJobsCount, 3);
      for (final controller in controllers.values) {
        await controller.close();
      }
    });

    test('burns a downloaded subtitle into the final video', () async {
      queueService.dispose();
      final directory = await Directory.systemTemp.createTemp('airdown_burn_');
      addTearDown(() => directory.delete(recursive: true));
      final output = File(
        '${directory.path}${Platform.pathSeparator}video.mp4',
      );
      final subtitle = File(
        '${directory.path}${Platform.pathSeparator}video.es.srt',
      );
      await output.writeAsString('original');
      await subtitle.writeAsString('1\n00:00:00,000 --> 00:00:01,000\nHola');

      final runner = MockProcessRunner();
      final process = MockProcess();
      when(() => process.stdout).thenAnswer((_) => const Stream.empty());
      when(() => process.stderr).thenAnswer((_) => const Stream.empty());
      when(() => process.exitCode).thenAnswer((_) async => 0);
      when(
        () => runner.start(
          any(),
          any(),
          workingDirectory: any(named: 'workingDirectory'),
          environment: any(named: 'environment'),
          includeParentEnvironment: any(named: 'includeParentEnvironment'),
          mode: any(named: 'mode'),
        ),
      ).thenAnswer((invocation) async {
        final arguments = invocation.positionalArguments[1] as List<String>;
        await File(arguments.last).writeAsString('video with subtitles');
        return process;
      });
      queueService = DownloadQueueService(
        extractorProvider: mockExtractor,
        ffprobeVerifier: mockFfprobe,
        ffmpegLocation: directory.path,
        processRunner: runner,
      );
      final job = DownloadJob(
        id: 'burn',
        url: 'https://example.com/video',
        title: 'Video',
        preset: Preset.videoCompatibility1080p,
        outputPath: output.path,
        createdAt: DateTime.now(),
        burnSubtitles: true,
        subtitleLanguages: 'es,en',
      );
      when(
        () => mockExtractor.executeDownload(
          any(),
          ffmpegLocation: any(named: 'ffmpegLocation'),
          onProcessStarted: any(named: 'onProcessStarted'),
        ),
      ).thenAnswer(
        (_) => Stream.value(
          job.copyWith(status: DownloadStatus.completed, progress: 1),
        ),
      );

      queueService.addJob(job);
      await Future<void>.delayed(const Duration(milliseconds: 80));

      expect(queueService.getJob('burn')?.status, DownloadStatus.completed);
      expect(await output.readAsString(), 'video with subtitles');
      expect(await subtitle.exists(), isFalse);
      verify(
        () => runner.start(
          any(),
          any(that: contains('libx264')),
          workingDirectory: any(named: 'workingDirectory'),
          environment: any(named: 'environment'),
          includeParentEnvironment: any(named: 'includeParentEnvironment'),
          mode: any(named: 'mode'),
        ),
      ).called(1);
    });

    test(
      'shutdown pauses jobs and first requests graceful termination',
      () async {
        final process = MockProcess();
        final exitCode = Completer<int>();
        final signals = <ProcessSignal>[];
        final controller = StreamController<DownloadJob>();
        when(() => process.exitCode).thenAnswer((_) => exitCode.future);
        when(() => process.kill(any())).thenAnswer((invocation) {
          final signal = invocation.positionalArguments.first as ProcessSignal;
          signals.add(signal);
          if (!exitCode.isCompleted) exitCode.complete(0);
          return true;
        });
        when(
          () => mockExtractor.executeDownload(
            any(),
            ffmpegLocation: any(named: 'ffmpegLocation'),
            onProcessStarted: any(named: 'onProcessStarted'),
          ),
        ).thenAnswer((invocation) {
          final onStarted =
              invocation.namedArguments[#onProcessStarted]
                  as void Function(Process)?;
          onStarted?.call(process);
          return controller.stream;
        });

        queueService.addJob(
          DownloadJob(
            id: 'shutdown_graceful',
            url: 'https://example.com/graceful',
            title: 'Graceful shutdown',
            preset: Preset.videoCompatibility720p,
            outputPath: 'C:/Downloads/graceful.mp4',
            createdAt: DateTime.now(),
          ),
        );
        await Future<void>.delayed(Duration.zero);

        await queueService.shutdown(pauseJobs: true);

        expect(signals, [ProcessSignal.sigterm]);
        expect(
          queueService.getJob('shutdown_graceful')?.status,
          DownloadStatus.paused,
        );
        await controller.close();
      },
    );

    test('shutdown force-kills only after the graceful timeout', () async {
      final process = MockProcess();
      final exitCode = Completer<int>();
      final signals = <ProcessSignal>[];
      final controller = StreamController<DownloadJob>();
      when(() => process.exitCode).thenAnswer((_) => exitCode.future);
      when(() => process.kill(any())).thenAnswer((invocation) {
        final signal = invocation.positionalArguments.first as ProcessSignal;
        signals.add(signal);
        if (signal == ProcessSignal.sigkill && !exitCode.isCompleted) {
          exitCode.complete(-1);
        }
        return true;
      });
      when(
        () => mockExtractor.executeDownload(
          any(),
          ffmpegLocation: any(named: 'ffmpegLocation'),
          onProcessStarted: any(named: 'onProcessStarted'),
        ),
      ).thenAnswer((invocation) {
        final onStarted =
            invocation.namedArguments[#onProcessStarted]
                as void Function(Process)?;
        onStarted?.call(process);
        return controller.stream;
      });

      queueService.addJob(
        DownloadJob(
          id: 'shutdown_timeout',
          url: 'https://example.com/timeout',
          title: 'Shutdown timeout',
          preset: Preset.videoCompatibility720p,
          outputPath: 'C:/Downloads/timeout.mp4',
          createdAt: DateTime.now(),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      await queueService.shutdown(
        pauseJobs: true,
        gracefulTimeout: const Duration(milliseconds: 5),
      );

      expect(signals, [ProcessSignal.sigterm, ProcessSignal.sigkill]);
      await controller.close();
    });

    test('shutdown persists paused jobs before disposing resources', () async {
      final tempDirectory = await Directory.systemTemp.createTemp(
        'airdown_shutdown_test_',
      );
      final controller = StreamController<DownloadJob>();
      final historyStorage = DownloadHistoryStorage(
        storageDirectoryPath: tempDirectory.path,
      );
      queueService.dispose();
      queueService = DownloadQueueService(
        extractorProvider: mockExtractor,
        ffprobeVerifier: mockFfprobe,
        historyStorage: historyStorage,
      );
      when(
        () => mockExtractor.executeDownload(
          any(),
          ffmpegLocation: any(named: 'ffmpegLocation'),
          onProcessStarted: any(named: 'onProcessStarted'),
        ),
      ).thenAnswer((_) => controller.stream);

      queueService.addJob(
        DownloadJob(
          id: 'persisted_shutdown',
          url: 'https://example.com/persisted',
          title: 'Persisted shutdown',
          preset: Preset.videoCompatibility720p,
          outputPath: 'C:/Downloads/persisted.mp4',
          createdAt: DateTime.now(),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      await queueService.shutdown(pauseJobs: true);
      final restoredJobs = await historyStorage.loadHistory();

      expect(restoredJobs, hasLength(1));
      expect(restoredJobs.single.status, DownloadStatus.paused);
      expect(restoredJobs.single.error, isNull);
      await controller.close();
      await tempDirectory.delete(recursive: true);
    });
  });
}
