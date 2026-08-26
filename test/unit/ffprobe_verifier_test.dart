import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:airdown/core/components/process_runner.dart';
import 'package:airdown/core/downloader/ffprobe_verifier.dart';

class MockProcessRunner extends Mock implements ProcessRunner {}

void main() {
  late MockProcessRunner mockProcessRunner;
  late FfprobeVerifier ffprobeVerifier;

  setUp(() {
    mockProcessRunner = MockProcessRunner();
    ffprobeVerifier = FfprobeVerifier(
      ffprobeExecutablePath: 'C:/AirDown/components/ffmpeg/current/ffprobe.exe',
      processRunner: mockProcessRunner,
    );
  });

  group('FfprobeVerifier - File Integrity and Metadata Analysis', () {
    test(
      'successfully validates media file with valid streams and duration',
      () async {
        final probeOutput = {
          'streams': [
            {
              'codec_type': 'video',
              'codec_name': 'h264',
              'width': 1920,
              'height': 1080,
              'r_frame_rate': '30/1',
            },
            {
              'codec_type': 'audio',
              'codec_name': 'aac',
              'sample_rate': '44100',
              'channels': 2,
            },
          ],
          'format': {
            'filename': 'C:/Downloads/video.mp4',
            'duration': '124.500000',
            'size': '45000000',
            'format_name': 'mov,mp4,m4a,3gp,3g2,mj2',
          },
        };

        when(
          () => mockProcessRunner.run(
            any(),
            any(),
            workingDirectory: any(named: 'workingDirectory'),
            environment: any(named: 'environment'),
            includeParentEnvironment: any(named: 'includeParentEnvironment'),
            runInShell: any(named: 'runInShell'),
          ),
        ).thenAnswer(
          (_) async => ProcessResult(1, 0, jsonEncode(probeOutput), ''),
        );

        final result = await ffprobeVerifier.verifyFile(
          'C:/Downloads/video.mp4',
        );

        expect(result.isValid, isTrue);
        expect(result.videoCodec, equals('h264'));
        expect(result.audioCodec, equals('aac'));
        expect(result.width, equals(1920));
        expect(result.height, equals(1080));
        expect(result.durationSeconds, closeTo(124.5, 0.1));
      },
    );

    test(
      'returns invalid result when ffprobe detects corrupted or truncated file',
      () async {
        when(
          () => mockProcessRunner.run(
            any(),
            any(),
            workingDirectory: any(named: 'workingDirectory'),
            environment: any(named: 'environment'),
            includeParentEnvironment: any(named: 'includeParentEnvironment'),
            runInShell: any(named: 'runInShell'),
          ),
        ).thenAnswer(
          (_) async => ProcessResult(
            1,
            1,
            '',
            'moov atom not found / invalid data found when processing input',
          ),
        );

        final result = await ffprobeVerifier.verifyFile(
          'C:/Downloads/corrupted.mp4',
        );

        expect(result.isValid, isFalse);
        expect(result.error, contains('invalid data'));
      },
    );
  });
}
