import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../components/hardware_capability_detector.dart';
import '../components/process_runner.dart';
import '../diagnostics/app_diagnostics.dart';
import 'media_analysis_model.dart';

typedef HardwareCapabilitiesProvider = Future<HardwareCapabilities> Function();
typedef MediaProgressCallback = void Function(MediaOperationProgress progress);
typedef MediaEncoderCallback = void Function(String encoder, bool usesGpu);

class MediaOperationProgress {
  final double fraction;
  final double processedSeconds;
  final double? totalSeconds;
  final String? speed;
  final int? frame;
  final int? totalSizeBytes;

  const MediaOperationProgress({
    required this.fraction,
    required this.processedSeconds,
    this.totalSeconds,
    this.speed,
    this.frame,
    this.totalSizeBytes,
  });
}

class MediaOperationCancelledException implements Exception {
  const MediaOperationCancelledException();

  @override
  String toString() => 'La operación multimedia fue cancelada.';
}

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
  Process? _activeProcess;
  bool _cancelRequested = false;

  MediaToolsService({
    required this.ffmpegExecutablePath,
    required this.ffprobeExecutablePath,
    this.processRunner = const SystemProcessRunner(),
    this.hardwareCapabilitiesProvider,
  });

  bool get lastOperationUsedGpu => lastVideoEncoder != 'CPU (libx264)';
  bool get hasActiveOperation => _activeProcess != null;

  Future<HardwareCapabilities?> _getHardwareCapabilities() {
    return _hardwareCapabilitiesFuture ??= () async {
      try {
        return await hardwareCapabilitiesProvider?.call();
      } catch (error, stackTrace) {
        AppDiagnostics.record(
          'tools.hardware_capabilities_failed',
          error: error,
          stackTrace: stackTrace,
        );
        return null;
      }
    }();
  }

  Future<ProcessResult> _runVideoTranscode({
    required List<String> argumentsBeforeEncoder,
    required List<String> argumentsAfterEncoder,
    double? durationSeconds,
    MediaProgressCallback? onProgress,
    MediaEncoderCallback? onEncoderChanged,
  }) async {
    final capabilities = await _getHardwareCapabilities();
    final hardwareEncoder = _selectHardwareEncoder(capabilities);
    if (hardwareEncoder != null) {
      onEncoderChanged?.call(hardwareEncoder.label, true);
      final result = await _executeFfmpeg(
        [
          ...argumentsBeforeEncoder,
          ...hardwareEncoder.arguments,
          '-pix_fmt',
          'yuv420p',
          ...argumentsAfterEncoder,
        ],
        durationSeconds: durationSeconds,
        onProgress: onProgress,
      );
      if (result.exitCode == 0) {
        lastVideoEncoder = hardwareEncoder.label;
        return result;
      }
    }

    lastVideoEncoder = 'CPU (libx264)';
    onEncoderChanged?.call(lastVideoEncoder, false);
    return _executeFfmpeg(
      [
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
      ],
      durationSeconds: durationSeconds,
      onProgress: onProgress,
    );
  }

  Future<ProcessResult> _executeFfmpeg(
    List<String> arguments, {
    double? durationSeconds,
    MediaProgressCallback? onProgress,
  }) async {
    if (onProgress == null) {
      return processRunner.run(ffmpegExecutablePath, arguments);
    }
    if (_activeProcess != null) {
      throw StateError('Ya hay una operación multimedia en ejecución.');
    }

    _cancelRequested = false;
    final process = await processRunner.start(ffmpegExecutablePath, [
      '-hide_banner',
      '-progress',
      'pipe:1',
      '-stats_period',
      '0.25',
      '-nostats',
      '-nostdin',
      ...arguments,
    ]);
    _activeProcess = process;

    final stderrFuture = process.stderr.transform(utf8.decoder).join();
    final stdoutBuffer = StringBuffer();
    var processedSeconds = 0.0;
    String? speed;
    int? frame;
    int? totalSize;

    try {
      await for (final line
          in process.stdout
              .transform(utf8.decoder)
              .transform(const LineSplitter())) {
        stdoutBuffer.writeln(line);
        final separator = line.indexOf('=');
        if (separator <= 0) continue;
        final key = line.substring(0, separator);
        final value = line.substring(separator + 1).trim();
        switch (key) {
          case 'out_time_us':
          case 'out_time_ms':
            final raw = int.tryParse(value);
            if (raw != null) processedSeconds = raw / 1000000;
            break;
          case 'out_time':
            processedSeconds = _parseFfmpegTimestamp(value) ?? processedSeconds;
            break;
          case 'speed':
            speed = value;
            break;
          case 'frame':
            frame = int.tryParse(value);
            break;
          case 'total_size':
            totalSize = int.tryParse(value);
            break;
          case 'progress':
            final total = durationSeconds;
            final fraction = value == 'end'
                ? 1.0
                : (total != null && total > 0
                      ? (processedSeconds / total).clamp(0.0, 0.99)
                      : 0.0);
            onProgress(
              MediaOperationProgress(
                fraction: fraction,
                processedSeconds: processedSeconds,
                totalSeconds: total,
                speed: speed,
                frame: frame,
                totalSizeBytes: totalSize,
              ),
            );
            break;
        }
      }

      final exitCode = await process.exitCode;
      final stderr = await stderrFuture;
      if (_cancelRequested) throw const MediaOperationCancelledException();
      return ProcessResult(
        process.pid,
        exitCode,
        stdoutBuffer.toString(),
        stderr,
      );
    } finally {
      if (identical(_activeProcess, process)) _activeProcess = null;
    }
  }

  double? _parseFfmpegTimestamp(String value) {
    final parts = value.split(':');
    if (parts.length != 3) return null;
    final hours = double.tryParse(parts[0]);
    final minutes = double.tryParse(parts[1]);
    final seconds = double.tryParse(parts[2]);
    if (hours == null || minutes == null || seconds == null) return null;
    return hours * 3600 + minutes * 60 + seconds;
  }

  Future<void> cancelActiveOperation() async {
    final process = _activeProcess;
    if (process == null) return;
    _cancelRequested = true;
    await _terminateProcessTree(process);
  }

  Future<void> shutdown() => cancelActiveOperation();

  Future<void> _terminateProcessTree(Process process) async {
    if (Platform.isWindows) {
      try {
        await Process.run('taskkill', [
          '/PID',
          '${process.pid}',
          '/T',
          '/F',
        ]).timeout(const Duration(seconds: 2));
        return;
      } catch (error, stackTrace) {
        AppDiagnostics.record(
          'tools.taskkill_failed',
          error: error,
          stackTrace: stackTrace,
          data: {'pid': process.pid},
        );
      }
    }
    try {
      process.kill(ProcessSignal.sigkill);
    } catch (error, stackTrace) {
      AppDiagnostics.record(
        'tools.direct_kill_failed',
        error: error,
        stackTrace: stackTrace,
        data: {'pid': process.pid},
      );
    }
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

    if (_activeProcess != null) {
      throw StateError('Ya hay una operación multimedia en ejecución.');
    }
    _cancelRequested = false;
    final process = await processRunner.start(ffprobeExecutablePath, [
      '-v',
      'error',
      '-show_format',
      '-show_streams',
      '-output_format',
      'json',
      filePath,
    ]);
    _activeProcess = process;
    ProcessResult res;
    try {
      final stdoutFuture = process.stdout.transform(utf8.decoder).join();
      final stderrFuture = process.stderr.transform(utf8.decoder).join();
      final exitCode = await process.exitCode;
      res = ProcessResult(
        process.pid,
        exitCode,
        await stdoutFuture,
        await stderrFuture,
      );
      if (_cancelRequested) throw const MediaOperationCancelledException();
    } finally {
      if (identical(_activeProcess, process)) _activeProcess = null;
    }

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
    double? durationSeconds,
    MediaProgressCallback? onProgress,
  }) async {
    final res = await _executeFfmpeg(
      ['-y', '-i', inputPath, '-c', 'copy', outputPath],
      durationSeconds: durationSeconds,
      onProgress: onProgress,
    );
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
    double? sourceDurationSeconds,
    MediaProgressCallback? onProgress,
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

    final requestedDuration = double.tryParse(duration?.trim() ?? '');
    final res = await _executeFfmpeg(
      args,
      durationSeconds: requestedDuration ?? sourceDurationSeconds,
      onProgress: onProgress,
    );
    if (res.exitCode != 0) {
      throw Exception('Error al generar GIF: ${res.stderr}');
    }
  }

  Future<void> normalizeAudio({
    required String inputPath,
    required String outputPath,
    double? durationSeconds,
    MediaProgressCallback? onProgress,
  }) async {
    final res = await _executeFfmpeg(
      [
        '-y',
        '-i',
        inputPath,
        '-c:v',
        'copy',
        '-af',
        'loudnorm=I=-14:LRA=11:TP=-1.5',
        outputPath,
      ],
      durationSeconds: durationSeconds,
      onProgress: onProgress,
    );
    if (res.exitCode != 0) {
      throw Exception('Error al normalizar audio: ${res.stderr}');
    }
  }

  Future<void> extractAudio({
    required String inputPath,
    required String outputPath,
    String format = 'mp3',
    double? durationSeconds,
    MediaProgressCallback? onProgress,
  }) async {
    final codecArg = format.toLowerCase() == 'mp3'
        ? ['-c:a', 'libmp3lame', '-b:a', '320k']
        : (format.toLowerCase() == 'm4a' || format.toLowerCase() == 'aac'
              ? ['-c:a', 'aac', '-b:a', '256k']
              : ['-c:a', 'copy']);

    final res = await _executeFfmpeg(
      ['-y', '-i', inputPath, '-vn', ...codecArg, outputPath],
      durationSeconds: durationSeconds,
      onProgress: onProgress,
    );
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
    double? durationSeconds,
    MediaProgressCallback? onProgress,
    MediaEncoderCallback? onEncoderChanged,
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
            durationSeconds: durationSeconds,
            onProgress: onProgress,
            onEncoderChanged: onEncoderChanged,
          )
        : await _executeFfmpeg(
            [...beforeEncoder, '-c', 'copy', outputPath],
            durationSeconds: durationSeconds,
            onProgress: onProgress,
          );
    if (res.exitCode != 0) {
      throw Exception('Error al recortar archivo: ${res.stderr}');
    }
  }

  Future<void> convertToVertical916({
    required String inputPath,
    required String outputPath,
    String mode = 'blur',
    double? durationSeconds,
    MediaProgressCallback? onProgress,
    MediaEncoderCallback? onEncoderChanged,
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
      argumentsAfterEncoder: ['-c:a', 'aac', '-b:a', '192k', outputPath],
      durationSeconds: durationSeconds,
      onProgress: onProgress,
      onEncoderChanged: onEncoderChanged,
    );
    if (res.exitCode != 0) {
      throw Exception('Error al convertir a 9:16 vertical: ${res.stderr}');
    }
  }

  Future<bool> verifyIntegrity(
    String inputPath, {
    double? durationSeconds,
    MediaProgressCallback? onProgress,
  }) async {
    final res = await _executeFfmpeg(
      ['-v', 'error', '-i', inputPath, '-f', 'null', '-'],
      durationSeconds: durationSeconds,
      onProgress: onProgress,
    );
    return res.exitCode == 0 && res.stderr.toString().trim().isEmpty;
  }

  Future<void> generateContactSheet({
    required String inputPath,
    required String outputPath,
    int columns = 3,
    int rows = 3,
    double? durationSeconds,
    MediaProgressCallback? onProgress,
  }) async {
    final frameCount = columns * rows;
    final interval = durationSeconds != null && durationSeconds > 0
        ? durationSeconds / frameCount
        : 10.0;
    final filter =
        'fps=1/${interval.toStringAsFixed(3)},scale=320:180,tile=${columns}x$rows';
    final res = await _executeFfmpeg(
      ['-y', '-i', inputPath, '-vf', filter, '-frames:v', '1', outputPath],
      durationSeconds: durationSeconds,
      onProgress: onProgress,
    );
    if (res.exitCode != 0) {
      throw Exception('Error al generar hoja de miniaturas: ${res.stderr}');
    }
  }

  Future<SilenceAnalysisResult> detectSilences({
    required String inputPath,
    double noiseDb = -30,
    double minDurationSec = 1.5,
    double? durationSeconds,
    MediaProgressCallback? onProgress,
  }) async {
    final res = await _executeFfmpeg(
      [
        '-i',
        inputPath,
        '-af',
        'silencedetect=noise=${noiseDb}dB:d=$minDurationSec',
        '-f',
        'null',
        '-',
      ],
      durationSeconds: durationSeconds,
      onProgress: onProgress,
    );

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
    bool hasVideo = false,
    double noiseDb = -30,
    double minDurationSec = 1.0,
    double? durationSeconds,
    MediaProgressCallback? onProgress,
    MediaEncoderCallback? onEncoderChanged,
  }) async {
    if (!hasVideo) {
      final res = await _executeFfmpeg(
        [
          '-y',
          '-i',
          inputPath,
          '-af',
          'silenceremove=stop_periods=-1:stop_duration=$minDurationSec:stop_threshold=${noiseDb}dB',
          outputPath,
        ],
        durationSeconds: durationSeconds,
        onProgress: onProgress,
      );
      if (res.exitCode != 0) {
        throw Exception('Error al eliminar silencios: ${res.stderr}');
      }
      return;
    }

    final silenceResult = await detectSilences(
      inputPath: inputPath,
      noiseDb: noiseDb,
      minDurationSec: minDurationSec,
      durationSeconds: durationSeconds,
      onProgress: onProgress == null
          ? null
          : (progress) => onProgress(
              MediaOperationProgress(
                fraction: progress.fraction * 0.2,
                processedSeconds: progress.processedSeconds,
                totalSeconds: progress.totalSeconds,
                speed: progress.speed,
                frame: progress.frame,
                totalSizeBytes: progress.totalSizeBytes,
              ),
            ),
    );

    if (silenceResult.intervals.isEmpty) {
      final copyResult = await _executeFfmpeg(
        ['-y', '-i', inputPath, '-map', '0', '-c', 'copy', outputPath],
        durationSeconds: durationSeconds,
        onProgress: onProgress,
      );
      if (copyResult.exitCode != 0) {
        throw Exception(
          'Error al copiar el archivo sin silencios detectados: ${copyResult.stderr}',
        );
      }
      return;
    }

    String keepExpression(String clock) {
      final removed = silenceResult.intervals
          .map(
            (interval) =>
                'between($clock\\,${interval.startSeconds.toStringAsFixed(6)}\\,${interval.endSeconds.toStringAsFixed(6)})',
          )
          .join('+');
      return 'not($removed)';
    }

    final videoExpression = keepExpression('t');
    final audioExpression = keepExpression('t');
    final expectedDuration = durationSeconds == null
        ? null
        : (durationSeconds - silenceResult.totalSilenceSeconds).clamp(
            0.01,
            durationSeconds,
          );
    final res = await _runVideoTranscode(
      argumentsBeforeEncoder: [
        '-y',
        '-i',
        inputPath,
        '-filter_complex',
        '[0:v:0]select=$videoExpression,setpts=N/FRAME_RATE/TB[v];'
            '[0:a:0]aselect=$audioExpression,asetpts=N/SR/TB[a]',
        '-map',
        '[v]',
        '-map',
        '[a]',
      ],
      argumentsAfterEncoder: ['-c:a', 'aac', '-b:a', '192k', outputPath],
      durationSeconds: expectedDuration,
      onProgress: onProgress == null
          ? null
          : (progress) => onProgress(
              MediaOperationProgress(
                fraction: 0.2 + progress.fraction * 0.8,
                processedSeconds: progress.processedSeconds,
                totalSeconds: progress.totalSeconds,
                speed: progress.speed,
                frame: progress.frame,
                totalSizeBytes: progress.totalSizeBytes,
              ),
            ),
      onEncoderChanged: onEncoderChanged,
    );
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
