import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:airdown/core/components/hardware_capability_detector.dart';
import 'package:airdown/core/components/process_runner.dart';

class MockHardwareRunner implements ProcessRunner {
  final String encodersOutput;
  final String hwaccelsOutput;
  final bool probeSucceeds;

  MockHardwareRunner({
    required this.encodersOutput,
    required this.hwaccelsOutput,
    this.probeSucceeds = true,
  });

  @override
  Future<ProcessResult> run(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
    Map<String, String>? environment,
    bool includeParentEnvironment = true,
    bool runInShell = false,
  }) async {
    if (arguments.contains('-encoders')) {
      return ProcessResult(1, 0, encodersOutput, '');
    }
    if (arguments.contains('-hwaccels')) {
      return ProcessResult(2, 0, hwaccelsOutput, '');
    }
    // Probe test
    if (arguments.contains('-c:v')) {
      return ProcessResult(
        3,
        probeSucceeds ? 0 : 1,
        '',
        probeSucceeds ? '' : 'GPU not supported',
      );
    }
    return ProcessResult(4, 0, '', '');
  }

  @override
  Future<Process> start(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
    Map<String, String>? environment,
    bool includeParentEnvironment = true,
    ProcessStartMode mode = ProcessStartMode.normal,
  }) {
    throw UnimplementedError();
  }
}

void main() {
  group('HardwareCapabilityDetector Unit Tests', () {
    test('persists and restores detected capabilities', () {
      const original = HardwareCapabilities(
        gpuModelName: 'NVIDIA GeForce RTX',
        nvencH264: true,
        nvencHevc: true,
        hwaccels: ['cuda', 'd3d11va'],
      );

      final restored = HardwareCapabilities.fromJson(original.toJson());

      expect(restored, original);
    });

    test('detects NVIDIA NVENC acceleration when probe succeeds', () async {
      const mockEncoders = '''
      V..... h264_nvenc           NVIDIA NVENC H.264 encoder (codec h264)
      V..... hevc_nvenc           NVIDIA NVENC hevc encoder (codec hevc)
      ''';
      const mockHwaccels = '''
      Hardware acceleration methods:
      cuda
      dxva2
      d3d11va
      ''';

      final runner = MockHardwareRunner(
        encodersOutput: mockEncoders,
        hwaccelsOutput: mockHwaccels,
        probeSucceeds: true,
      );

      final detector = HardwareCapabilityDetector(processRunner: runner);
      final caps = await detector.detectCapabilities('ffmpeg.exe');

      expect(caps.hasGpuAcceleration, isTrue);
      expect(caps.nvencH264, isTrue);
      expect(caps.nvencHevc, isTrue);
      expect(caps.primaryGpuEngine, equals('NVIDIA NVENC'));
      expect(caps.hwaccels, containsAll(['cuda', 'dxva2', 'd3d11va']));
    });

    test('falls back to CPU when no GPU encoders are available', () async {
      const mockEncoders = '''
      V..... libx264              libx264 H.264 / AVC / MPEG-4 AVC / MPEG-4 part 10 (codec h264)
      ''';
      const mockHwaccels = 'Hardware acceleration methods:';

      final runner = MockHardwareRunner(
        encodersOutput: mockEncoders,
        hwaccelsOutput: mockHwaccels,
      );

      final detector = HardwareCapabilityDetector(processRunner: runner);
      final caps = await detector.detectCapabilities('ffmpeg.exe');

      expect(caps.hasGpuAcceleration, isFalse);
      expect(caps.primaryGpuEngine, equals('CPU (Software)'));
    });
  });
}
