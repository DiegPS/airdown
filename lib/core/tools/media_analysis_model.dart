import 'package:equatable/equatable.dart';

class MediaRecommendation extends Equatable {
  final String actionType;

  const MediaRecommendation({required this.actionType});

  @override
  List<Object?> get props => [actionType];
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

  bool get canRemuxToUniversalMp4 {
    if (!isVideo || !isMkvOrWebm) return false;
    final video = videoCodec?.toLowerCase() ?? '';
    final audio = audioCodec?.toLowerCase() ?? '';
    final videoCompatible = video == 'h264' || video.startsWith('avc1');
    final audioCompatible =
        audio.isEmpty ||
        audio == 'aac' ||
        audio.startsWith('mp4a') ||
        audio == 'mp3';
    final subtitlesCompatible = subtitleTracks.every((track) {
      final codec = track.toLowerCase();
      return codec.startsWith('mov_text') || codec.startsWith('tx3g');
    });
    return videoCompatible && audioCompatible && subtitlesCompatible;
  }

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

    if (canRemuxToUniversalMp4) {
      list.add(const MediaRecommendation(actionType: 'remux_mp4'));
    }

    if (isVideo && hasMultipleAudioTracks) {
      list.add(const MediaRecommendation(actionType: 'extract_audio'));
    } else if (isVideo) {
      list.add(const MediaRecommendation(actionType: 'extract_audio'));
    }

    if (isAudioOnly) {
      list.add(const MediaRecommendation(actionType: 'normalize_audio'));
    } else if (isVideo) {
      list.add(const MediaRecommendation(actionType: 'normalize_audio'));
    }

    if (isVideo && (durationSeconds == null || durationSeconds! <= 120)) {
      list.add(const MediaRecommendation(actionType: 'create_gif'));
    }

    if (isVideo &&
        (videoResolution?.contains('1920x1080') == true ||
            videoResolution?.contains('2560x1440') == true ||
            videoResolution?.contains('3840x2160') == true ||
            videoResolution?.contains('1280x720') == true)) {
      list.add(const MediaRecommendation(actionType: 'vertical_916'));
    }

    if (durationSeconds != null && durationSeconds! > 60) {
      list.add(const MediaRecommendation(actionType: 'trim'));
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
