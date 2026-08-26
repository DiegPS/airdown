import 'package:equatable/equatable.dart';

class MediaRecommendation extends Equatable {
  final String title;
  final String description;
  final String badgeText;
  final String actionLabel;
  final String
  actionType; // 'remux_mp4', 'extract_audio', 'normalize_audio', 'create_gif'

  const MediaRecommendation({
    required this.title,
    required this.description,
    required this.badgeText,
    required this.actionLabel,
    required this.actionType,
  });

  @override
  List<Object?> get props => [
    title,
    description,
    badgeText,
    actionLabel,
    actionType,
  ];
}

class MediaFileAnalysis extends Equatable {
  final String filePath;
  final String fileName;
  final int fileSizeBytes;
  final double? durationSeconds;
  final String? containerFormat;
  final String? videoCodec;
  final String? videoResolution;
  final double? fps;
  final int? videoBitrateKbps;
  final String? audioCodec;
  final int? audioSampleRate;
  final int? audioChannels;
  final int? audioBitrateKbps;
  final List<String> audioTracks;
  final List<String> subtitleTracks;

  const MediaFileAnalysis({
    required this.filePath,
    required this.fileName,
    required this.fileSizeBytes,
    this.durationSeconds,
    this.containerFormat,
    this.videoCodec,
    this.videoResolution,
    this.fps,
    this.videoBitrateKbps,
    this.audioCodec,
    this.audioSampleRate,
    this.audioChannels,
    this.audioBitrateKbps,
    this.audioTracks = const [],
    this.subtitleTracks = const [],
  });

  bool get isVideo => videoCodec != null && videoCodec!.isNotEmpty;
  bool get isAudioOnly =>
      !isVideo && audioCodec != null && audioCodec!.isNotEmpty;

  bool get isMkvOrWebm {
    final fmt = containerFormat?.toLowerCase() ?? '';
    final name = fileName.toLowerCase();
    return fmt.contains('matroska') ||
        fmt.contains('webm') ||
        name.endsWith('.mkv') ||
        name.endsWith('.webm');
  }

  bool get isMp4 {
    final fmt = containerFormat?.toLowerCase() ?? '';
    final name = fileName.toLowerCase();
    return fmt.contains('mp4') ||
        fmt.contains('mov') ||
        name.endsWith('.mp4') ||
        name.endsWith('.mov');
  }

  bool get hasMultipleAudioTracks => audioTracks.length > 1;
  bool get hasSubtitles => subtitleTracks.isNotEmpty;

  String get formattedDuration {
    if (durationSeconds == null || durationSeconds! <= 0) return '--:--';
    final totalSec = durationSeconds!.toInt();
    final m = (totalSec ~/ 60).remainder(60).toString().padLeft(2, '0');
    final s = (totalSec % 60).toString().padLeft(2, '0');
    final h = totalSec ~/ 3600;
    if (h > 0) return '$h:$m:$s';
    return '$m:$s';
  }

  String get formattedSize {
    final mb = fileSizeBytes / (1024 * 1024);
    if (mb >= 1024) {
      return '${(mb / 1024).toStringAsFixed(2)} GB';
    }
    return '${mb.toStringAsFixed(1)} MB';
  }

  List<MediaRecommendation> get recommendations {
    final list = <MediaRecommendation>[];

    if (isVideo && isMkvOrWebm) {
      list.add(
        const MediaRecommendation(
          title: 'Convertir a MP4 sin recodificar',
          description: 'Cambia de contenedor MKV a MP4 universal en ~2 segundos sin pérdida de calidad.',
          badgeText: 'Recomendado · Instantáneo',
          actionLabel: 'Remux a MP4',
          actionType: 'remux_mp4',
        ),
      );
    }

    if (isVideo && hasMultipleAudioTracks) {
      list.add(
        MediaRecommendation(
          title: 'Múltiples pistas de audio detectadas',
          description:
              'Se detectaron ${audioTracks.length} pistas. Puedes extraer una pista de audio independiente.',
          badgeText: '${audioTracks.length} Pistas de Audio',
          actionLabel: 'Extraer Audio',
          actionType: 'extract_audio',
        ),
      );
    } else if (isVideo) {
      list.add(
        const MediaRecommendation(
          title: 'Extraer pista de audio',
          description: 'Guarda el audio en MP3 320 kbps o AAC de alta fidelidad sin procesar video.',
          badgeText: 'Audio Puro',
          actionLabel: 'Extraer MP3',
          actionType: 'extract_audio',
        ),
      );
    }

    if (isAudioOnly) {
      list.add(
        const MediaRecommendation(
          title: 'Normalizar volumen del audio',
          description: 'Aplica el estándar broadcast EBU R128 (-14 LUFS) para evitar picos y partes bajas.',
          badgeText: 'EBU R128',
          actionLabel: 'Normalizar',
          actionType: 'normalize_audio',
        ),
      );
    } else if (isVideo) {
      list.add(
        const MediaRecommendation(
          title: 'Nivelar volumen del audio',
          description: 'Ajusta la sonoridad del audio con loudnorm preservando el video original.',
          badgeText: 'Loudnorm',
          actionLabel: 'Nivelar Audio',
          actionType: 'normalize_audio',
        ),
      );
    }

    if (isVideo && (durationSeconds == null || durationSeconds! <= 120)) {
      list.add(
        const MediaRecommendation(
          title: 'Crear GIF / WebP animado',
          description: 'Convierte un fragmento en GIF de alta fidelidad con paleta optimizada.',
          badgeText: 'Palettegen',
          actionLabel: 'Crear GIF',
          actionType: 'create_gif',
        ),
      );
    }

    if (isVideo &&
        (videoResolution?.contains('1920x1080') == true ||
            videoResolution?.contains('2560x1440') == true ||
            videoResolution?.contains('3840x2160') == true ||
            videoResolution?.contains('1280x720') == true)) {
      list.add(
        const MediaRecommendation(
          title: 'Adaptar a formato vertical (9:16)',
          description: 'Convierte este video horizontal a 9:16 para TikTok, Reels o Shorts con fondo borroso.',
          badgeText: 'Shorts & TikTok',
          actionLabel: 'Convertir a 9:16',
          actionType: 'vertical_916',
        ),
      );
    }

    if (durationSeconds != null && durationSeconds! > 60) {
      list.add(
        const MediaRecommendation(
          title: 'Recortar fragmento específico',
          description: 'Corta por timestamps con modo rápido sin pérdida o frame-perfect.',
          badgeText: 'Trim',
          actionLabel: 'Recortar',
          actionType: 'trim',
        ),
      );
    }

    return list;
  }

  @override
  List<Object?> get props => [
    filePath,
    fileName,
    fileSizeBytes,
    durationSeconds,
    containerFormat,
    videoCodec,
    videoResolution,
    fps,
    videoBitrateKbps,
    audioCodec,
    audioSampleRate,
    audioChannels,
    audioBitrateKbps,
    audioTracks,
    subtitleTracks,
  ];
}
