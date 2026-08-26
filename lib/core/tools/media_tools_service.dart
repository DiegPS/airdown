import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../components/hardware_capability_detector.dart';
import '../components/process_runner.dart';
import 'media_analysis_model.dart';

typedef HardwareCapabilitiesProvider = Future<HardwareCapabilities> Function();

class SilenceInterval {
  final double startSeconds;
  final double endSeconds;
  final double durationSeconds;

  const SilenceInterval({
    required this.startSeconds,
    required this.endSeconds,
    required this.durationSeconds,
  });
}

class SilenceAnalysisResult {
  final List<SilenceInterval> intervals;
  final double totalSilenceSeconds;

  const SilenceAnalysisResult({
    required this.intervals,
    required this.totalSilenceSeconds,
  });

  String get formattedTotalSilence {
    final totalSec = totalSilenceSeconds.toInt();
    final m = (totalSec ~/ 60).remainder(60).toString().padLeft(2, '0');
    final s = (totalSec % 60).toString().padLeft(2, '0');
    final h = totalSec ~/ 3600;
    if (h > 0) return '$h:$m:$s';
    return '$m:$s';
  }
}

class MediaToolsService {
  final String ffmpegExecutablePath;
  final String ffprobeExecutablePath;
  final ProcessRunner processRunner;
  final HardwareCapabilitiesProvider? hardwareCapabilitiesProvider;
  Future<HardwareCapabilities?>? _hardwareCapabilitiesFuture;
  String lastVideoEncoder = 'CPU (libx264)';

  MediaToolsService({
    required this.ffmpegExecutablePath,
    required this.ffprobeExecutablePath,
    this.processRunner = const SystemProcessRunner(),
    this.hardwareCapabilitiesProvider,
  });

  bool get lastOperationUsedGpu => lastVideoEncoder != 'CPU (libx264)';

  Future<HardwareCapabilities?> _getHardwareCapabilities() {
    return _hardwareCapabilitiesFuture ??= () async {
      try {
        return await hardwareCapabilitiesProvider?.call();
      } catch (_) {
        return null;
      }
    }();
  }

  Future<ProcessResult> _runVideoTranscode({
    required List<String> argumentsBeforeEncoder,
    required List<String> argumentsAfterEncoder,
  }) async {
    final capabilities = await _getHardwareCapabilities();
    final hardwareEncoder = _selectHardwareEncoder(capabilities);
    if (hardwareEncoder != null) {
      final result = await processRunner.run(ffmpegExecutablePath, [
        ...argumentsBeforeEncoder,
        ...hardwareEncoder.arguments,
        '-pix_fmt',
        'yuv420p',
        ...argumentsAfterEncoder,
      ]);
      if (result.exitCode == 0) {
        lastVideoEncoder = hardwareEncoder.label;
        return result;
      }
    }

    lastVideoEncoder = 'CPU (libx264)';
    return processRunner.run(ffmpegExecutablePath, [
      ...argumentsBeforeEncoder,
      '-c:v',
      'libx264',
      '-preset',
      'fast',
      '-crf',
      '18',
      '-pix_fmt',
      'yuv420p',
      ...argumentsAfterEncoder,
    ]);
  }

  _HardwareEncoder? _selectHardwareEncoder(HardwareCapabilities? capabilities) {
    if (capabilities == null) return null;
    final gpuName = capabilities.gpuModelName?.toLowerCase() ?? '';
    if (capabilities.nvencH264) {
      return const _HardwareEncoder('NVIDIA NVENC', [
        '-c:v',
        'h264_nvenc',
        '-preset',
        'p4',
        '-cq',
        '19',
        '-b:v',
        '0',
      ]);
    }
    if ((gpuName.contains('amd') || gpuName.contains('radeon')) &&
        capabilities.amfH264) {
      return const _HardwareEncoder('AMD AMF', [
        '-c:v',
        'h264_amf',
        '-quality',
        'balanced',
      ]);
    }
    if (capabilities.qsvH264) {
      return const _HardwareEncoder('Intel Quick Sync', [
        '-c:v',
        'h264_qsv',
        '-preset',
        'fast',
        '-global_quality',
        '20',
      ]);
    }
    if (capabilities.amfH264) {
      return const _HardwareEncoder('AMD AMF', [
        '-c:v',
        'h264_amf',
        '-quality',
        'balanced',
      ]);
    }
    return null;
  }

  Future<MediaFileAnalysis> analyzeFile(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw FileNotFoundException('El archivo "$filePath" no existe.');
    }

    final fileSize = await file.length();
    final fileName = p.basename(filePath);

    final res = await processRunner.run(ffprobeExecutablePath, [
      '-v',
      'error',
      '-show_format',
      '-show_streams',
      '-output_format',
      'json',
      filePath,
    ]);

    if (res.exitCode != 0) {
      throw Exception('FFprobe falló al analizar el archivo: ${res.stderr}');
    }

    final Map<String, dynamic> data =
        jsonDecode(res.stdout.toString().trim()) as Map<String, dynamic>;
    final format = data['format'] as Map<String, dynamic>? ?? {};
    final streams =
        (data['streams'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .toList() ??
        [];

    final durationSec = double.tryParse(format['duration']?.toString() ?? '');
    final container =
        format['format_long_name']?.toString() ??
        format['format_name']?.toString();

    String? videoCodec;
    String? resolution;
    double? fps;
    int? videoBitrate;

    String? audioCodec;
    int? sampleRate;
    int? channels;
    int? audioBitrate;

    final List<String> audioTracks = [];
    final List<String> subtitleTracks = [];

    for (final stream in streams) {
      final codecType = stream['codec_type']?.toString();
      final codecName = stream['codec_name']?.toString();
      final title =
          stream['tags']?['title']?.toString() ??
          stream['tags']?['language']?.toString() ??
          codecName;

      if (codecType == 'video' && videoCodec == null) {
        videoCodec = codecName?.toUpperCase();
        final w = stream['width'];
        final h = stream['height'];
        if (w != null && h != null) {
          resolution = '${w}x$h';
        }
        final rFrameRate = stream['r_frame_rate']?.toString();
        if (rFrameRate != null && rFrameRate.contains('/')) {
          final parts = rFrameRate.split('/');
          final num = double.tryParse(parts[0]);
          final den = double.tryParse(parts[1]);
          if (num != null && den != null && den > 0) {
            fps = double.parse((num / den).toStringAsFixed(2));
          }
        }
        videoBitrate =
            int.tryParse(stream['bit_rate']?.toString() ?? '') != null
            ? (int.parse(stream['bit_rate'].toString()) ~/ 1000)
            : null;
      } else if (codecType == 'audio') {
        if (audioCodec == null) {
          audioCodec = codecName?.toUpperCase();
          sampleRate = int.tryParse(stream['sample_rate']?.toString() ?? '');
          channels = int.tryParse(stream['channels']?.toString() ?? '');
          audioBitrate =
              int.tryParse(stream['bit_rate']?.toString() ?? '') != null
              ? (int.parse(stream['bit_rate'].toString()) ~/ 1000)
              : null;
        }
        audioTracks.add(
          '$codecName (${title ?? 'Pista ${audioTracks.length + 1}'})',
        );
      } else if (codecType == 'subtitle') {
        subtitleTracks.add(
          '$codecName (${title ?? 'Subtítulo ${subtitleTracks.length + 1}'})',
        );
      }
    }

    return MediaFileAnalysis(
      filePath: filePath,
      fileName: fileName,
      fileSizeBytes: fileSize,
      durationSeconds: durationSec,
      containerFormat: container,
      videoCodec: videoCodec,
      videoResolution: resolution,
      fps: fps,
      videoBitrateKbps: videoBitrate,
      audioCodec: audioCodec,
      audioSampleRate: sampleRate,
      audioChannels: channels,
      audioBitrateKbps: audioBitrate,
      audioTracks: audioTracks,
      subtitleTracks: subtitleTracks,
    );
  }

  Future<void> remuxMedia({
    required String inputPath,
    required String outputPath,
  }) async {
    final res = await processRunner.run(ffmpegExecutablePath, [
      '-y',
      '-i',
      inputPath,
      '-c',
      'copy',
      outputPath,
    ]);
    if (res.exitCode != 0) {
      throw Exception('Error al realizar Remux: ${res.stderr}');
    }
  }

  Future<void> createGif({
    required String inputPath,
    required String outputPath,
    String? startTime,
    String? duration,
    int fps = 15,
    int width = 480,
  }) async {
    final filter =
        'fps=$fps,scale=$width:-1:flags=lanczos,split[s0][s1];[s0]palettegen[p];[s1][p]paletteuse';
    final List<String> args = [
      '-y',
      if (startTime != null && startTime.trim().isNotEmpty) ...[
        '-ss',
        startTime.trim(),
      ],
      if (duration != null && duration.trim().isNotEmpty) ...[
        '-t',
        duration.trim(),
      ],
      '-i',
      inputPath,
      '-vf',
      filter,
      '-loop',
      '0',
      outputPath,
    ];

    final res = await processRunner.run(ffmpegExecutablePath, args);
    if (res.exitCode != 0) {
      throw Exception('Error al generar GIF: ${res.stderr}');
    }
  }

  Future<void> normalizeAudio({
    required String inputPath,
    required String outputPath,
  }) async {
    final res = await processRunner.run(ffmpegExecutablePath, [
      '-y',
      '-i',
      inputPath,
      '-c:v',
      'copy',
      '-af',
      'loudnorm',
      outputPath,
    ]);
    if (res.exitCode != 0) {
      throw Exception('Error al normalizar audio: ${res.stderr}');
    }
  }

  Future<void> extractAudio({
    required String inputPath,
    required String outputPath,
    String format = 'mp3',
  }) async {
    final codecArg = format.toLowerCase() == 'mp3'
        ? ['-c:a', 'libmp3lame', '-b:a', '320k']
        : (format.toLowerCase() == 'm4a' || format.toLowerCase() == 'aac'
              ? ['-c:a', 'aac', '-b:a', '256k']
              : ['-c:a', 'copy']);

    final res = await processRunner.run(ffmpegExecutablePath, [
      '-y',
      '-i',
      inputPath,
      '-vn',
      ...codecArg,
      outputPath,
    ]);
    if (res.exitCode != 0) {
      throw Exception('Error al extraer audio: ${res.stderr}');
    }
  }

  Future<void> trimMedia({
    required String inputPath,
    required String outputPath,
    required String startTime,
    required String endTime,
    bool exactReencode = false,
  }) async {
    final beforeEncoder = <String>[
      '-y',
      '-ss',
      startTime.trim(),
      '-to',
      endTime.trim(),
      '-i',
      inputPath,
    ];
    final res = exactReencode
        ? await _runVideoTranscode(
            argumentsBeforeEncoder: beforeEncoder,
            argumentsAfterEncoder: ['-c:a', 'aac', '-b:a', '192k', outputPath],
          )
        : await processRunner.run(ffmpegExecutablePath, [
            ...beforeEncoder,
            '-c',
            'copy',
            outputPath,
          ]);
    if (res.exitCode != 0) {
      throw Exception('Error al recortar archivo: ${res.stderr}');
    }
  }

  Future<void> convertToVertical916({
    required String inputPath,
    required String outputPath,
    String mode = 'blur',
  }) async {
    String filter;
    if (mode == 'crop') {
      filter = 'crop=ih*9/16:ih:(iw-ow)/2:0,scale=1080:1920';
    } else if (mode == 'pad') {
      filter = 'scale=1080:1920:force_original_aspect_ratio=decrease,pad=1080:1920:(ow-iw)/2:(oh-ih)/2:black';
    } else {
      filter = '[0:v]scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920,boxblur=20:1[bg];[0:v]scale=1080:1920:force_original_aspect_ratio=decrease[fg];[bg][fg]overlay=(W-w)/2:(H-h)/2';
    }

    final res = await _runVideoTranscode(
      argumentsBeforeEncoder: ['-y', '-i', inputPath, '-lavfi', filter],
      argumentsAfterEncoder: ['-c:a', 'copy', outputPath],
    );
    if (res.exitCode != 0) {
      throw Exception('Error al convertir a 9:16 vertical: ${res.stderr}');
    }
  }

  Future<bool> verifyIntegrity(String inputPath) async {
    final res = await processRunner.run(ffmpegExecutablePath, [
      '-v',
      'error',
      '-i',
      inputPath,
      '-f',
      'null',
      '-',
    ]);
    return res.exitCode == 0 && res.stderr.toString().trim().isEmpty;
  }

  Future<void> generateContactSheet({
    required String inputPath,
    required String outputPath,
    int columns = 3,
    int rows = 3,
  }) async {
    final filter =
        'select=\'not(mod(n\\,500))\',scale=320:180,tile=${columns}x$rows';
    final res = await processRunner.run(ffmpegExecutablePath, [
      '-y',
      '-i',
      inputPath,
      '-vf',
      filter,
      '-frames:v',
      '1',
      outputPath,
    ]);
    if (res.exitCode != 0) {
      throw Exception('Error al generar hoja de miniaturas: ${res.stderr}');
    }
  }

  Future<SilenceAnalysisResult> detectSilences({
    required String inputPath,
    double noiseDb = -30,
    double minDurationSec = 1.5,
  }) async {
    final res = await processRunner.run(ffmpegExecutablePath, [
      '-i',
      inputPath,
      '-af',
      'silencedetect=noise=${noiseDb}dB:d=$minDurationSec',
      '-f',
      'null',
      '-',
    ]);

    final stderr = res.stderr.toString();
    final intervals = <SilenceInterval>[];
    final startRegex = RegExp(r'silence_start:\s*([\d\.]+)');
    final endRegex = RegExp(
      r'silence_end:\s*([\d\.]+)\s*\|\s*silence_duration:\s*([\d\.]+)',
    );

    double? currentStart;
    for (final line in stderr.split('\n')) {
      final startMatch = startRegex.firstMatch(line);
      if (startMatch != null) {
        currentStart = double.tryParse(startMatch.group(1)!);
      }
      final endMatch = endRegex.firstMatch(line);
      if (endMatch != null && currentStart != null) {
        final end = double.tryParse(endMatch.group(1)!);
        final dur = double.tryParse(endMatch.group(2)!);
        if (end != null && dur != null) {
          intervals.add(
            SilenceInterval(
              startSeconds: currentStart,
              endSeconds: end,
              durationSeconds: dur,
            ),
          );
        }
        currentStart = null;
      }
    }

    final total = intervals.fold<double>(
      0.0,
      (acc, item) => acc + item.durationSeconds,
    );
    return SilenceAnalysisResult(
      intervals: intervals,
      totalSilenceSeconds: total,
    );
  }

  Future<void> removeSilences({
    required String inputPath,
    required String outputPath,
    double noiseDb = -30,
    double minDurationSec = 1.0,
  }) async {
    final res = await processRunner.run(ffmpegExecutablePath, [
      '-y',
      '-i',
      inputPath,
      '-af',
      'silenceremove=stop_periods=-1:stop_duration=$minDurationSec:stop_threshold=${noiseDb}dB',
      '-c:v',
      'copy',
      outputPath,
    ]);
    if (res.exitCode != 0) {
      throw Exception('Error al eliminar silencios: ${res.stderr}');
    }
  }
}

class _HardwareEncoder {
  final String label;
  final List<String> arguments;

  const _HardwareEncoder(this.label, this.arguments);
}

class FileNotFoundException implements Exception {
  final String message;
  FileNotFoundException(this.message);
  @override
  String toString() => message;
}
