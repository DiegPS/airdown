import 'dart:convert';

import 'package:equatable/equatable.dart';

import '../components/process_runner.dart';

class MediaVerificationResult extends Equatable {
  final bool isValid;
  final String? videoCodec;
  final String? audioCodec;
  final double? durationSeconds;
  final int? width;
  final int? height;
  final int? fileSizeBytes;
  final String? error;

  const MediaVerificationResult({
    required this.isValid,
    this.videoCodec,
    this.audioCodec,
    this.durationSeconds,
    this.width,
    this.height,
    this.fileSizeBytes,
    this.error,
  });

  @override
  List<Object?> get props => [
    isValid,
    videoCodec,
    audioCodec,
    durationSeconds,
    width,
    height,
    fileSizeBytes,
    error,
  ];
}

class FfprobeVerifier {
  final String ffprobeExecutablePath;
  final ProcessRunner processRunner;

  const FfprobeVerifier({
    required this.ffprobeExecutablePath,
    this.processRunner = const SystemProcessRunner(),
  });

  Future<MediaVerificationResult> verifyFile(String filePath) async {
    try {
      final result = await processRunner.run(ffprobeExecutablePath, [
        '-v',
        'error',
        '-show_entries',
        'format=duration,size,format_name:stream=codec_type,codec_name,width,height',
        '-of',
        'json',
        filePath,
      ]);

      if (result.exitCode != 0) {
        return MediaVerificationResult(
          isValid: false,
          error: result.stderr.toString().isNotEmpty
              ? result.stderr.toString()
              : 'ffprobe devolvió un código de error ${result.exitCode}',
        );
      }

      final data = jsonDecode(result.stdout.toString()) as Map<String, dynamic>;
      final streams = data['streams'] as List<dynamic>? ?? [];
      final format = data['format'] as Map<String, dynamic>? ?? {};

      String? videoCodec;
      String? audioCodec;
      int? width;
      int? height;

      for (final s in streams) {
        if (s is Map<String, dynamic>) {
          final type = s['codec_type']?.toString();
          if (type == 'video' && videoCodec == null) {
            videoCodec = s['codec_name']?.toString();
            width = s['width'] is num ? (s['width'] as num).toInt() : null;
            height = s['height'] is num ? (s['height'] as num).toInt() : null;
          } else if (type == 'audio' && audioCodec == null) {
            audioCodec = s['codec_name']?.toString();
          }
        }
      }

      final durationSec = format['duration'] != null
          ? double.tryParse(format['duration'].toString())
          : null;
      final size = format['size'] != null
          ? int.tryParse(format['size'].toString())
          : null;

      return MediaVerificationResult(
        isValid: true,
        videoCodec: videoCodec,
        audioCodec: audioCodec,
        durationSeconds: durationSec,
        width: width,
        height: height,
        fileSizeBytes: size,
      );
    } catch (e) {
      return MediaVerificationResult(
        isValid: false,
        error: 'Error al ejecutar ffprobe: $e',
      );
    }
  }
}
