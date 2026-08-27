import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:airdown/core/components/process_runner.dart';
import 'package:airdown/core/downloader/download_job.dart';
import 'package:airdown/core/downloader/error_interpreter.dart';
import 'package:airdown/core/downloader/preset_engine.dart';
import 'package:airdown/core/downloader/yt_dlp_provider.dart';

class MockProcessRunner extends Mock implements ProcessRunner {}

class MockProcess extends Mock implements Process {}

void stubStartedProcess(
  MockProcessRunner runner, {
  required String stdout,
  required String stderr,
  required int exitCode,
}) {
  final process = MockProcess();
  when(() => process.stdout)
      .thenAnswer((_) => Stream.value(utf8.encode(stdout)));
  when(() => process.stderr)
      .thenAnswer((_) => Stream.value(utf8.encode(stderr)));
  when(() => process.exitCode).thenAnswer((_) async => exitCode);
  when(
    () => runner.start(
      any(),
      any(),
      workingDirectory: any(named: 'workingDirectory'),
      environment: any(named: 'environment'),
      includeParentEnvironment: any(named: 'includeParentEnvironment'),
      mode: any(named: 'mode'),
    ),
  ).thenAnswer((_) async => process);
}

void main() {
  setUpAll(() {
    registerFallbackValue(ProcessStartMode.normal);
  });

  late MockProcessRunner mockProcessRunner;
  late YtDlpProvider ytDlpProvider;

  setUp(() {
    mockProcessRunner = MockProcessRunner();
    ytDlpProvider = YtDlpProvider(
      ytDlpExecutablePath: 'C:/AirDown/components/yt-dlp/current/yt-dlp.exe',
      processRunner: mockProcessRunner,
      errorInterpreter: const ErrorInterpreter(),
    );
  });

  group('YtDlpProvider - fetchMediaInfo', () {
    test(
      'successfully fetches and parses media info from stdout JSON',
      () async {
        final sampleJson = {
          'id': 'test_video_id',
          'title': 'Flutter Windows Desktop Deep Dive',
          'uploader': 'Google Developers',
          'duration': 540,
          'webpage_url': 'https://youtube.com/watch?v=test_video_id',
          'thumbnail': 'https://img.youtube.com/vi/test_video_id/0.jpg',
          '_type': 'video',
        };

        stubStartedProcess(
          mockProcessRunner,
          stdout: jsonEncode(sampleJson),
          stderr: '',
          exitCode: 0,
        );

        final mediaInfo = await ytDlpProvider.fetchMediaInfo(
          'https://youtube.com/watch?v=test_video_id',
        );

        expect(mediaInfo.id, equals('test_video_id'));
        expect(mediaInfo.title, equals('Flutter Windows Desktop Deep Dive'));
        expect(mediaInfo.uploader, equals('Google Developers'));
        expect(mediaInfo.durationSeconds, equals(540));
      },
    );

    test('throws semantic exception when yt-dlp returns error code', () async {
      stubStartedProcess(
        mockProcessRunner,
        stdout: '',
        stderr: 'ERROR: [youtube] test_id: Private video. Sign in if you have been granted access',
        exitCode: 1,
      );

      expect(
        () async => await ytDlpProvider.fetchMediaInfo(
          'https://youtube.com/watch?v=test_id',
        ),
        throwsA(isA<PrivateVideoException>()),
      );
    });
  });

  group('YtDlpProvider - executeDownload Stream', () {
    test('emits downloading, processing and completed states with progress updates', () async {
      final mockProcess = MockProcess();
      final stdoutController = StreamController<List<int>>();
      final stderrController = StreamController<List<int>>();

      when(() => mockProcess.stdout).thenAnswer((_) => stdoutController.stream);
      when(() => mockProcess.stderr).thenAnswer((_) => stderrController.stream);
      when(() => mockProcess.exitCode).thenAnswer((_) async => 0);

      when(
        () => mockProcessRunner.start(
          any(),
          any(),
          workingDirectory: any(named: 'workingDirectory'),
          environment: any(named: 'environment'),
          includeParentEnvironment: any(named: 'includeParentEnvironment'),
          mode: any(named: 'mode'),
        ),
      ).thenAnswer((_) async => mockProcess);

      final initialJob = DownloadJob(
        id: 'job_1',
        url: 'https://youtube.com/watch?v=test_video_id',
        title: 'Flutter Desktop',
        preset: Preset.videoCompatibility1080p,
        outputPath: 'C:/Downloads/video.mp4',
        createdAt: DateTime.now(),
      );

      final emittedJobs = <DownloadJob>[];
      final subscription = ytDlpProvider.executeDownload(initialJob).listen((
        job,
      ) {
        emittedJobs.add(job);
      });

      // Simulate stdout progress template: downloaded/total|speed|eta|percent
      await Future.delayed(const Duration(milliseconds: 10));
      stdoutController.add(utf8.encode('5000000/10000000|1048576|5|50.0%\n'));
      await Future.delayed(const Duration(milliseconds: 10));
      stdoutController.add(
        utf8.encode('[Merger] Merging formats into "C:/Downloads/video.mp4"\n'),
      );
      await Future.delayed(const Duration(milliseconds: 10));
      stdoutController.add(utf8.encode('10000000/10000000|1048576|0|100.0%\n'));
      stdoutController.add(
        utf8.encode(
          '__AIRDOWN_FILE__C:/Downloads/video.mp4\n'
          '[SplitChapters] Chapter 001; Destination: C:/Downloads/video - Chapters/001 - Intro.mp4\n',
        ),
      );
      await Future.delayed(const Duration(milliseconds: 10));

      await stdoutController.close();
      await stderrController.close();
      await Future.delayed(const Duration(milliseconds: 20));
      await subscription.cancel();

      expect(emittedJobs.isNotEmpty, isTrue);

      // Verify intermediate downloading status
      final downloadingJob = emittedJobs.firstWhere(
        (j) => j.status == DownloadStatus.downloading && j.progress > 0,
      );
      expect(downloadingJob.progress, closeTo(0.5, 0.01));
      expect(downloadingJob.speedBytesPerSec, equals(1048576));
      expect(downloadingJob.etaSeconds, equals(5));

      // Verify processing state emitted
      expect(
        emittedJobs.any((j) => j.status == DownloadStatus.processing),
        isTrue,
      );

      // Verify completion state
      final lastJob = emittedJobs.last;
      expect(lastJob.status, equals(DownloadStatus.completed));
      expect(lastJob.progress, equals(1.0));
      expect(lastJob.outputPath, 'C:/Downloads/video.mp4');
      expect(lastJob.outputPaths, contains('C:/Downloads/video.mp4'));
      expect(
        lastJob.outputPaths,
        contains('C:/Downloads/video - Chapters/001 - Intro.mp4'),
      );
    });

    test('marks archive duplicates as skipped instead of completed', () async {
      final process = MockProcess();
      when(() => process.stdout).thenAnswer(
        (_) => Stream.value(
          utf8.encode(
            '[download] abc has already been recorded in the archive\n',
          ),
        ),
      );
      when(() => process.stderr).thenAnswer((_) => const Stream.empty());
      when(() => process.exitCode).thenAnswer((_) async => 0);
      when(
        () => mockProcessRunner.start(
          any(),
          any(),
          workingDirectory: any(named: 'workingDirectory'),
          environment: any(named: 'environment'),
          includeParentEnvironment: any(named: 'includeParentEnvironment'),
          mode: any(named: 'mode'),
        ),
      ).thenAnswer((_) async => process);

      final job = DownloadJob(
        id: 'duplicate',
        url: 'https://youtube.com/watch?v=duplicate',
        title: 'Duplicate',
        preset: Preset.videoCompatibility1080p,
        outputPath: 'C:/Downloads/duplicate.mp4',
        createdAt: DateTime.now(),
      );

      final emitted = await ytDlpProvider.executeDownload(job).toList();
      expect(emitted.last.status, DownloadStatus.skipped);
    });
  });
}
