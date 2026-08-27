import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:airdown/core/components/hardware_capability_detector.dart';
import 'package:airdown/core/components/process_runner.dart';
import 'package:airdown/core/tools/media_tools_service.dart';

class MockProcessRunner implements ProcessRunner {
  final Map<String, ProcessResult> responses;
  final List<List<String>> recordedCalls = [];

  MockProcessRunner(this.responses);

  @override
  Future<ProcessResult> run(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
    Map<String, String>? environment,
    bool includeParentEnvironment = true,
    bool runInShell = false,
  }) async {
    recordedCalls.add([executable, ...arguments]);
    for (final key in responses.keys) {
      if (arguments.any((arg) => arg.contains(key))) {
        return responses[key]!;
      }
    }
    return ProcessResult(1234, 0, '{}', '');
  }

  @override
  Future<Process> start(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
    Map<String, String>? environment,
    bool includeParentEnvironment = true,
    ProcessStartMode mode = ProcessStartMode.normal,
  }) async {
    recordedCalls.add([executable, ...arguments]);
    for (final key in responses.keys) {
      if (arguments.any((arg) => arg.contains(key))) {
        return _CompletedProcess(responses[key]!);
      }
    }
    return _CompletedProcess(ProcessResult(1234, 0, '{}', ''));
  }
}

class _CompletedProcess implements Process {
  final ProcessResult result;
  final StreamController<List<int>> _stdinController = StreamController();

  _CompletedProcess(this.result);

  @override
  int get pid => result.pid;

  @override
  Future<int> get exitCode => Future.value(result.exitCode);

  @override
  Stream<List<int>> get stdout =>
      Stream.value(utf8.encode(result.stdout.toString()));

  @override
  Stream<List<int>> get stderr =>
      Stream.value(utf8.encode(result.stderr.toString()));

  @override
  IOSink get stdin => IOSink(_stdinController.sink);

  @override
  bool kill([ProcessSignal signal = ProcessSignal.sigterm]) => true;
}

void main() {
  late File tempVideoFile;

  setUp(() async {
    tempVideoFile = File('${Directory.systemTemp.path}/test_sample.mp4');
    await tempVideoFile.writeAsString('mock video binary content');
  });

  tearDown(() async {
    if (await tempVideoFile.exists()) {
      await tempVideoFile.delete();
    }
  });

  group('MediaToolsService Unit Tests', () {
    test('analyzeFile parses streams and format from ffprobe json', () async {
      const mockFfprobeJson = '''
      {
        "format": {
          "format_name": "mov,mp4,m4a,3gp,3g2,mj2",
          "format_long_name": "QuickTime / MOV",
          "duration": "125.500000"
        },
        "streams": [
          {
            "codec_type": "video",
            "codec_name": "h264",
            "width": 1920,
            "height": 1080,
            "r_frame_rate": "60/1",
            "bit_rate": "4500000"
          },
          {
            "codec_type": "audio",
            "codec_name": "aac",
            "sample_rate": "48000",
            "channels": 2,
            "bit_rate": "192000",
            "tags": {
              "language": "spa",
              "title": "Español Estéreo"
            }
          },
          {
            "codec_type": "subtitle",
            "codec_name": "subrip",
            "tags": {
              "language": "eng",
              "title": "English CC"
            }
          }
        ]
      }
      ''';

      final runner = MockProcessRunner({
        'test_sample.mp4': ProcessResult(1, 0, mockFfprobeJson, ''),
      });

      final service = MediaToolsService(
        ffmpegExecutablePath: 'ffmpeg.exe',
        ffprobeExecutablePath: 'ffprobe.exe',
        processRunner: runner,
      );

      final analysis = await service.analyzeFile(tempVideoFile.path);

      expect(analysis.fileName, equals('test_sample.mp4'));
      expect(analysis.durationSeconds, equals(125.5));
      expect(analysis.formattedDuration, equals('02:05'));
      expect(analysis.videoCodec, equals('H264'));
      expect(analysis.videoResolution, equals('1920x1080'));
      expect(analysis.fps, equals(60.0));
      expect(analysis.videoBitrateKbps, equals(4500));
      expect(analysis.audioCodec, equals('AAC'));
      expect(analysis.audioSampleRate, equals(48000));
      expect(analysis.audioChannels, equals(2));
      expect(analysis.audioTracks.length, equals(1));
      expect(analysis.subtitleTracks.length, equals(1));
    });

    test('remuxMedia passes -c copy to ffmpeg', () async {
      final runner = MockProcessRunner({});
      final service = MediaToolsService(
        ffmpegExecutablePath: 'ffmpeg.exe',
        ffprobeExecutablePath: 'ffprobe.exe',
        processRunner: runner,
      );

      await service.remuxMedia(
        inputPath: 'sample.mkv',
        outputPath: 'output.mp4',
      );

      expect(runner.recordedCalls.length, equals(1));
      final call = runner.recordedCalls.first;
      expect(call, contains('-c'));
      expect(call, contains('copy'));
    });

    test('createGif passes palettegen and paletteuse filters', () async {
      final runner = MockProcessRunner({});
      final service = MediaToolsService(
        ffmpegExecutablePath: 'ffmpeg.exe',
        ffprobeExecutablePath: 'ffprobe.exe',
        processRunner: runner,
      );

      await service.createGif(
        inputPath: 'video.mp4',
        outputPath: 'clip.gif',
        startTime: '00:00:10',
        duration: '5',
      );

      expect(runner.recordedCalls.length, equals(1));
      final call = runner.recordedCalls.first;
      expect(call, contains('-vf'));
      expect(
        call.any(
          (arg) => arg.contains('palettegen') && arg.contains('paletteuse'),
        ),
        isTrue,
      );
    });

    test('normalizeAudio passes loudnorm audio filter', () async {
      final runner = MockProcessRunner({});
      final service = MediaToolsService(
        ffmpegExecutablePath: 'ffmpeg.exe',
        ffprobeExecutablePath: 'ffprobe.exe',
        processRunner: runner,
      );

      await service.normalizeAudio(
        inputPath: 'podcast.mp3',
        outputPath: 'podcast_normalized.mp3',
      );

      expect(runner.recordedCalls.length, equals(1));
      final call = runner.recordedCalls.first;
      expect(call, contains('-af'));
      expect(call, contains('loudnorm=I=-14:LRA=11:TP=-1.5'));
    });

    test('trimMedia executes quick copy and exact re-encode modes', () async {
      final runner = MockProcessRunner({});
      final service = MediaToolsService(
        ffmpegExecutablePath: 'ffmpeg.exe',
        ffprobeExecutablePath: 'ffprobe.exe',
        processRunner: runner,
      );

      // Fast mode
      await service.trimMedia(
        inputPath: 'video.mp4',
        outputPath: 'video_trim.mp4',
        startTime: '00:01:00',
        endTime: '00:02:00',
        exactReencode: false,
      );

      expect(runner.recordedCalls.length, equals(1));
      expect(runner.recordedCalls.first, contains('-c'));
      expect(runner.recordedCalls.first, contains('copy'));

      // Exact mode
      await service.trimMedia(
        inputPath: 'video.mp4',
        outputPath: 'video_trim_exact.mp4',
        startTime: '00:01:00',
        endTime: '00:02:00',
        exactReencode: true,
      );

      expect(runner.recordedCalls.length, equals(2));
      expect(runner.recordedCalls.last, contains('-c:v'));
      expect(runner.recordedCalls.last, contains('libx264'));
    });

    test('convertToVertical916 applies blur, crop or pad filters', () async {
      final runner = MockProcessRunner({});
      final service = MediaToolsService(
        ffmpegExecutablePath: 'ffmpeg.exe',
        ffprobeExecutablePath: 'ffprobe.exe',
        processRunner: runner,
      );

      await service.convertToVertical916(
        inputPath: 'horizontal.mp4',
        outputPath: 'vertical.mp4',
        mode: 'blur',
      );

      expect(runner.recordedCalls.length, equals(1));
      expect(runner.recordedCalls.first, contains('-lavfi'));
      expect(
        runner.recordedCalls.first.any((arg) => arg.contains('boxblur')),
        isTrue,
      );
    });

    test('uses NVIDIA NVENC for video re-encoding when available', () async {
      final runner = MockProcessRunner({});
      var capabilityChecks = 0;
      final service = MediaToolsService(
        ffmpegExecutablePath: 'ffmpeg.exe',
        ffprobeExecutablePath: 'ffprobe.exe',
        processRunner: runner,
        hardwareCapabilitiesProvider: () async {
          capabilityChecks++;
          return const HardwareCapabilities(nvencH264: true);
        },
      );

      await service.trimMedia(
        inputPath: 'video.mp4',
        outputPath: 'exact.mp4',
        startTime: '00:00:01',
        endTime: '00:00:05',
        exactReencode: true,
      );
      await service.convertToVertical916(
        inputPath: 'video.mp4',
        outputPath: 'vertical.mp4',
      );

      expect(capabilityChecks, 1);
      expect(runner.recordedCalls, hasLength(2));
      expect(runner.recordedCalls.first, contains('h264_nvenc'));
      expect(runner.recordedCalls.last, contains('h264_nvenc'));
      expect(service.lastVideoEncoder, 'NVIDIA NVENC');
      expect(service.lastOperationUsedGpu, isTrue);
    });

    test('falls back to libx264 when the GPU encoder fails', () async {
      final runner = MockProcessRunner({
        'h264_nvenc': ProcessResult(1, 1, '', 'NVENC initialization failed'),
      });
      final service = MediaToolsService(
        ffmpegExecutablePath: 'ffmpeg.exe',
        ffprobeExecutablePath: 'ffprobe.exe',
        processRunner: runner,
        hardwareCapabilitiesProvider: () async =>
            const HardwareCapabilities(nvencH264: true),
      );

      await service.convertToVertical916(
        inputPath: 'video.mp4',
        outputPath: 'vertical.mp4',
      );

      expect(runner.recordedCalls, hasLength(2));
      expect(runner.recordedCalls.first, contains('h264_nvenc'));
      expect(runner.recordedCalls.last, contains('libx264'));
      expect(service.lastVideoEncoder, 'CPU (libx264)');
      expect(service.lastOperationUsedGpu, isFalse);
    });

    test('selects Intel QSV before AMD AMF when both are usable', () async {
      final runner = MockProcessRunner({});
      final service = MediaToolsService(
        ffmpegExecutablePath: 'ffmpeg.exe',
        ffprobeExecutablePath: 'ffprobe.exe',
        processRunner: runner,
        hardwareCapabilitiesProvider: () async =>
            const HardwareCapabilities(qsvH264: true, amfH264: true),
      );

      await service.trimMedia(
        inputPath: 'video.mp4',
        outputPath: 'exact.mp4',
        startTime: '0',
        endTime: '5',
        exactReencode: true,
      );

      expect(runner.recordedCalls.single, contains('h264_qsv'));
      expect(service.lastVideoEncoder, 'Intel Quick Sync');
    });

    test('prefers AMD AMF when the detected primary GPU is Radeon', () async {
      final runner = MockProcessRunner({});
      final service = MediaToolsService(
        ffmpegExecutablePath: 'ffmpeg.exe',
        ffprobeExecutablePath: 'ffprobe.exe',
        processRunner: runner,
        hardwareCapabilitiesProvider: () async => const HardwareCapabilities(
          gpuModelName: 'AMD Radeon RX 7800 XT',
          qsvH264: true,
          amfH264: true,
        ),
      );

      await service.convertToVertical916(
        inputPath: 'video.mp4',
        outputPath: 'vertical.mp4',
      );

      expect(runner.recordedCalls.single, contains('h264_amf'));
      expect(service.lastVideoEncoder, 'AMD AMF');
    });

    test('verifyIntegrity scans with null muxer', () async {
      final runner = MockProcessRunner({'null': ProcessResult(1, 0, '', '')});
      final service = MediaToolsService(
        ffmpegExecutablePath: 'ffmpeg.exe',
        ffprobeExecutablePath: 'ffprobe.exe',
        processRunner: runner,
      );

      final isValid = await service.verifyIntegrity('clean_video.mp4');
      expect(isValid, isTrue);
      expect(runner.recordedCalls.last, contains('-f'));
      expect(runner.recordedCalls.last, contains('null'));
    });

    test('generateContactSheet applies tile filter', () async {
      final runner = MockProcessRunner({});
      final service = MediaToolsService(
        ffmpegExecutablePath: 'ffmpeg.exe',
        ffprobeExecutablePath: 'ffprobe.exe',
        processRunner: runner,
      );

      await service.generateContactSheet(
        inputPath: 'movie.mp4',
        outputPath: 'storyboard.jpg',
        columns: 4,
        rows: 4,
      );

      expect(runner.recordedCalls.length, equals(1));
      expect(runner.recordedCalls.first, contains('-vf'));
      expect(
        runner.recordedCalls.first.any((arg) => arg.contains('tile=4x4')),
        isTrue,
      );
    });

    test(
      'detectSilences parses silence_start and silence_end from stderr',
      () async {
        const mockStderr = '''
      [silencedetect @ 000001] silence_start: 12.35
      [silencedetect @ 000001] silence_end: 15.85 | silence_duration: 3.50
      [silencedetect @ 000001] silence_start: 30.10
      [silencedetect @ 000001] silence_end: 32.60 | silence_duration: 2.50
      ''';

        final runner = MockProcessRunner({
          'silencedetect': ProcessResult(1, 0, '', mockStderr),
        });

        final service = MediaToolsService(
          ffmpegExecutablePath: 'ffmpeg.exe',
          ffprobeExecutablePath: 'ffprobe.exe',
          processRunner: runner,
        );

        final res = await service.detectSilences(inputPath: 'podcast.mp4');

        expect(res.intervals.length, equals(2));
        expect(res.intervals[0].startSeconds, equals(12.35));
        expect(res.intervals[0].endSeconds, equals(15.85));
        expect(res.intervals[0].durationSeconds, equals(3.50));
        expect(res.totalSilenceSeconds, equals(6.0));
        expect(res.formattedTotalSilence, equals('00:06'));
      },
    );

    test('removeSilences executes silenceremove audio filter', () async {
      final runner = MockProcessRunner({});
      final service = MediaToolsService(
        ffmpegExecutablePath: 'ffmpeg.exe',
        ffprobeExecutablePath: 'ffprobe.exe',
        processRunner: runner,
      );

      await service.removeSilences(
        inputPath: 'podcast.mp4',
        outputPath: 'podcast_clean.mp4',
      );

      expect(runner.recordedCalls.length, equals(1));
      final call = runner.recordedCalls.first;
      expect(call, contains('-af'));
      expect(call.any((arg) => arg.contains('silenceremove')), isTrue);
    });

    test('removeSilences cuts video and audio on the same timeline', () async {
      const mockStderr = '''
      [silencedetect @ 000001] silence_start: 5.0
      [silencedetect @ 000001] silence_end: 8.0 | silence_duration: 3.0
      ''';
      final runner = MockProcessRunner({
        'silencedetect': ProcessResult(1, 0, '', mockStderr),
      });
      final service = MediaToolsService(
        ffmpegExecutablePath: 'ffmpeg.exe',
        ffprobeExecutablePath: 'ffprobe.exe',
        processRunner: runner,
      );

      await service.removeSilences(
        inputPath: 'interview.mp4',
        outputPath: 'interview_clean.mp4',
        hasVideo: true,
        durationSeconds: 30,
      );

      expect(runner.recordedCalls, hasLength(2));
      final transcode = runner.recordedCalls.last;
      expect(transcode, contains('-filter_complex'));
      expect(transcode.any((arg) => arg.contains('[0:v:0]select=')), isTrue);
      expect(transcode.any((arg) => arg.contains('[0:a:0]aselect=')), isTrue);
      expect(transcode, contains('libx264'));
      expect(transcode, isNot(contains('copy')));
    });
  });
}
