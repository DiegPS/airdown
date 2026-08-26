import 'package:equatable/equatable.dart';

class MediaFormat extends Equatable {
  final String formatId;
  final String ext;
  final String? resolution;
  final int? height;
  final int? width;
  final int? fps;
  final String? vcodec;
  final String? acodec;
  final int? filesize;
  final int? bitrate;
  final String? language;

  const MediaFormat({
    required this.formatId,
    required this.ext,
    this.resolution,
    this.height,
    this.width,
    this.fps,
    this.vcodec,
    this.acodec,
    this.filesize,
    this.bitrate,
    this.language,
  });

  bool get isVideo => vcodec != null && vcodec != 'none';
  bool get isAudio => acodec != null && acodec != 'none';
  bool get isVideoOnly => isVideo && !isAudio;
  bool get isAudioOnly => isAudio && !isVideo;
  bool get isCompleteMedia => isVideo && isAudio;

  factory MediaFormat.fromJson(Map<String, dynamic> json) {
    return MediaFormat(
      formatId: (json['format_id'] ?? '').toString(),
      ext: (json['ext'] ?? '').toString(),
      resolution: json['resolution']?.toString(),
      height: json['height'] is num ? (json['height'] as num).toInt() : null,
      width: json['width'] is num ? (json['width'] as num).toInt() : null,
      fps: json['fps'] is num ? (json['fps'] as num).toInt() : null,
      vcodec: json['vcodec']?.toString(),
      acodec: json['acodec']?.toString(),
      filesize: json['filesize'] is num
          ? (json['filesize'] as num).toInt()
          : (json['filesize_approx'] is num
                ? (json['filesize_approx'] as num).toInt()
                : null),
      bitrate: json['tbr'] is num
          ? (json['tbr'] as num).toInt()
          : (json['abr'] is num ? (json['abr'] as num).toInt() : null),
      language: json['language']?.toString(),
    );
  }

  @override
  List<Object?> get props => [
    formatId,
    ext,
    resolution,
    height,
    width,
    fps,
    vcodec,
    acodec,
    filesize,
    bitrate,
    language,
  ];
}

class PlaylistEntry extends Equatable {
  final String id;
  final String title;
  final String? url;
  final int? durationSeconds;
  final String? uploader;
  final String? thumbnail;

  const PlaylistEntry({
    required this.id,
    required this.title,
    this.url,
    this.durationSeconds,
    this.uploader,
    this.thumbnail,
  });

  factory PlaylistEntry.fromJson(Map<String, dynamic> json) {
    return PlaylistEntry(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Video').toString(),
      url: (json['webpage_url'] ?? json['url'] ?? '').toString(),
      durationSeconds: json['duration'] is num
          ? (json['duration'] as num).toInt()
          : null,
      uploader: json['uploader']?.toString(),
      thumbnail: json['thumbnail']?.toString(),
    );
  }

  @override
  List<Object?> get props => [
    id,
    title,
    url,
    durationSeconds,
    uploader,
    thumbnail,
  ];
}

class MediaInfo extends Equatable {
  final String id;
  final String title;
  final String? uploader;
  final String? channel;
  final String? description;
  final int? durationSeconds;
  final String? thumbnail;
  final String url;
  final String? extractor;
  final bool isPlaylist;
  final List<MediaFormat> formats;
  final List<PlaylistEntry>? playlistEntries;

  const MediaInfo({
    required this.id,
    required this.title,
    this.uploader,
    this.channel,
    this.description,
    this.durationSeconds,
    this.thumbnail,
    required this.url,
    this.extractor,
    this.isPlaylist = false,
    this.formats = const [],
    this.playlistEntries,
  });

  String get formattedDuration {
    if (durationSeconds == null || durationSeconds! <= 0) return '00:00';
    final duration = Duration(seconds: durationSeconds!);
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (hours > 0) {
      return '$hours:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }

  List<String> get availableAudioLanguages {
    final langs = <String>{};
    for (final f in formats) {
      if (f.isAudio && f.language != null && f.language!.isNotEmpty) {
        langs.add(f.language!);
      }
    }
    return langs.toList();
  }

  factory MediaInfo.fromJson(Map<String, dynamic> json) {
    final isPlaylist = json['_type'] == 'playlist';
    final List<MediaFormat> formatsList = [];
    if (json['formats'] is List) {
      for (final f in json['formats']) {
        if (f is Map<String, dynamic>) {
          formatsList.add(MediaFormat.fromJson(f));
        }
      }
    }

    final List<PlaylistEntry> entriesList = [];
    if (isPlaylist && json['entries'] is List) {
      for (final e in json['entries']) {
        if (e is Map<String, dynamic>) {
          entriesList.add(PlaylistEntry.fromJson(e));
        }
      }
    }

    return MediaInfo(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Sin título').toString(),
      uploader: json['uploader']?.toString() ?? json['channel']?.toString(),
      channel: json['channel']?.toString() ?? json['uploader']?.toString(),
      description: json['description']?.toString(),
      durationSeconds: json['duration'] is num
          ? (json['duration'] as num).toInt()
          : null,
      thumbnail:
          json['thumbnail']?.toString() ??
          (json['thumbnails'] is List && (json['thumbnails'] as List).isNotEmpty
              ? (json['thumbnails'] as List).last['url']?.toString()
              : null),
      url: (json['webpage_url'] ?? json['url'] ?? '').toString(),
      extractor:
          json['extractor_key']?.toString() ?? json['extractor']?.toString(),
      isPlaylist: isPlaylist,
      formats: formatsList,
      playlistEntries: isPlaylist ? entriesList : null,
    );
  }

  @override
  List<Object?> get props => [
    id,
    title,
    uploader,
    channel,
    description,
    durationSeconds,
    thumbnail,
    url,
    extractor,
    isPlaylist,
    formats,
    playlistEntries,
  ];
}
