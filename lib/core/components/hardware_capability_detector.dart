import 'dart:io';

import 'package:equatable/equatable.dart';

import 'process_runner.dart';
import '../diagnostics/app_diagnostics.dart';

class HardwareCapabilities extends Equatable {
  final String? gpuModelName;
  final bool nvencH264;
  final bool nvencHevc;
  final bool nvencAv1;
  final bool qsvH264;
  final bool amfH264;
  final List<String> hwaccels;

  const HardwareCapabilities({
    this.gpuModelName,
    this.nvencH264 = false,
    this.nvencHevc = false,
    this.nvencAv1 = false,
    this.qsvH264 = false,
    this.amfH264 = false,
    this.hwaccels = const [],
  });

  bool get hasGpuAcceleration =>
      nvencH264 || nvencHevc || nvencAv1 || qsvH264 || amfH264;

  Map<String, dynamic> toJson() => {
    'gpuModelName': gpuModelName,
    'nvencH264': nvencH264,
    'nvencHevc': nvencHevc,
    'nvencAv1': nvencAv1,
    'qsvH264': qsvH264,
    'amfH264': amfH264,
    'hwaccels': hwaccels,
  };

  factory HardwareCapabilities.fromJson(Map<String, dynamic> json) =>
      HardwareCapabilities(
        gpuModelName: json['gpuModelName'] as String?,
        nvencH264: json['nvencH264'] as bool? ?? false,
        nvencHevc: json['nvencHevc'] as bool? ?? false,
        nvencAv1: json['nvencAv1'] as bool? ?? false,
        qsvH264: json['qsvH264'] as bool? ?? false,
        amfH264: json['amfH264'] as bool? ?? false,
        hwaccels: (json['hwaccels'] as List<dynamic>? ?? const [])
            .whereType<String>()
            .toList(),
      );

  String get primaryGpuEngine {
    if (gpuModelName != null && gpuModelName!.isNotEmpty) {
      return gpuModelName!;
    }
    if (nvencH264 || nvencHevc || nvencAv1) return 'NVIDIA NVENC';
    if (qsvH264) return 'Intel QSV';
    if (amfH264) return 'AMD AMF';
    return 'CPU (Software)';
  }

  @override
  List<Object?> get props => [
    gpuModelName,
    nvencH264,
    nvencHevc,
    nvencAv1,
    qsvH264,
    amfH264,
    hwaccels,
  ];
}

class HardwareCapabilityDetector {
  final ProcessRunner processRunner;

  const HardwareCapabilityDetector({
    this.processRunner = const SystemProcessRunner(),
  });

  Future<HardwareCapabilities> detectCapabilities(
    String ffmpegExecutablePath,
  ) async {
    // 1. Detect GPU Model Name (Windows / Linux / macOS)
    String? gpuModelName = await _detectGpuModelName();

    // 2. Query compiled encoders
    final encodersRes = await processRunner.run(ffmpegExecutablePath, [
      '-encoders',
    ]);
    final encodersOutput = encodersRes.stdout.toString();

    // 3. Query hardware accelerators
    final hwaccelsRes = await processRunner.run(ffmpegExecutablePath, [
      '-hwaccels',
    ]);
    final hwaccelsOutput = hwaccelsRes.stdout.toString();
    final hwaccels = hwaccelsOutput
        .split('\n')
        .map((s) => s.trim())
        .where(
          (s) => s.isNotEmpty && !s.contains('Hardware acceleration methods:'),
        )
        .toList();

    // 4. Test hardware encoders with 0.1s probe (256x256 ensures meeting GPU ASIC min dimension requirements)
    bool nvencH264 = false;
    bool nvencHevc = false;
    bool nvencAv1 = false;
    bool qsvH264 = false;
    bool amfH264 = false;

    if (encodersOutput.contains('h264_nvenc')) {
      nvencH264 = await _probeEncoder(ffmpegExecutablePath, 'h264_nvenc');
    }
    if (encodersOutput.contains('hevc_nvenc')) {
      nvencHevc = await _probeEncoder(ffmpegExecutablePath, 'hevc_nvenc');
    }
    if (encodersOutput.contains('av1_nvenc')) {
      nvencAv1 = await _probeEncoder(ffmpegExecutablePath, 'av1_nvenc');
    }
    if (encodersOutput.contains('h264_qsv')) {
      qsvH264 = await _probeEncoder(ffmpegExecutablePath, 'h264_qsv');
    }
    if (encodersOutput.contains('h264_amf')) {
      amfH264 = await _probeEncoder(ffmpegExecutablePath, 'h264_amf');
    }

    return HardwareCapabilities(
      gpuModelName: gpuModelName,
      nvencH264: nvencH264,
      nvencHevc: nvencHevc,
      nvencAv1: nvencAv1,
      qsvH264: qsvH264,
      amfH264: amfH264,
      hwaccels: hwaccels,
    );
  }

  Future<String?> _detectGpuModelName() async {
    try {
      if (Platform.environment.containsKey('FLUTTER_TEST')) {
        return null;
      }
      if (Platform.isWindows) {
        final res = await processRunner.run('powershell', [
          '-NoProfile',
          '-Command',
          'Get-CimInstance Win32_VideoController | Select-Object -ExpandProperty Name',
        ]);
        if (res.exitCode == 0) {
          final lines = res.stdout
              .toString()
              .split('\n')
              .map((l) => l.trim())
              .where((l) => l.isNotEmpty)
              .toList();
          final dedicated = lines.firstWhere(
            (l) =>
                !l.toLowerCase().contains('virtual') &&
                !l.toLowerCase().contains('basic') &&
                !l.toLowerCase().contains('remote') &&
                (l.toLowerCase().contains('nvidia') ||
                    l.toLowerCase().contains('geforce') ||
                    l.toLowerCase().contains('rtx') ||
                    l.toLowerCase().contains('radeon') ||
                    l.toLowerCase().contains('intel arc')),
            orElse: () => lines.firstWhere(
              (l) => !l.toLowerCase().contains('virtual'),
              orElse: () => '',
            ),
          );
          if (dedicated.isNotEmpty) return dedicated;
        }
      }
    } catch (error, stackTrace) {
      AppDiagnostics.record(
        'hardware.gpu_name_detection_failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
    return null;
  }

  Future<bool> _probeEncoder(String ffmpegPath, String encoderName) async {
    try {
      final res = await processRunner.run(ffmpegPath, [
        '-f',
        'lavfi',
        '-i',
        'color=c=black:s=256x256:d=0.1',
        '-c:v',
        encoderName,
        '-f',
        'null',
        '-',
      ]);
      return res.exitCode == 0;
    } catch (error, stackTrace) {
      AppDiagnostics.record(
        'hardware.encoder_probe_failed',
        error: error,
        stackTrace: stackTrace,
        data: {'encoder': encoderName},
      );
      return false;
    }
  }
}
