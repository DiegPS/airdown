import 'dart:math';

import 'package:equatable/equatable.dart';

import 'preset_engine.dart';

class DownloadJobId {
  static final Random _random = Random.secure();

  static String create({String? suffix}) {
    final timestamp = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final entropy = List.generate(
      12,
      (_) => _random.nextInt(16).toRadixString(16),
    ).join();
    return suffix == null
        ? '$timestamp-$entropy'
        : '$timestamp-$entropy-$suffix';
  }
}

enum DownloadStatus {
  queued,
  fetchingMetadata,
  downloading,
  processing,
  verifying,
  completed,
  skipped,
  failed,
  paused,
  canceled;

  String get label {
    switch (this) {
      case DownloadStatus.queued:
        return 'En cola';
      case DownloadStatus.fetchingMetadata:
        return 'Obteniendo info';
      case DownloadStatus.downloading:
        return 'Descargando';
      case DownloadStatus.processing:
        return 'Procesando multimedia';
      case DownloadStatus.verifying:
        return 'Verificando archivo';
      case DownloadStatus.completed:
        return 'Completado';
      case DownloadStatus.skipped:
        return 'Omitido (ya descargado)';
      case DownloadStatus.failed:
        return 'Error';
      case DownloadStatus.paused:
        return 'Pausado';
      case DownloadStatus.canceled:
        return 'Cancelado';
    }
  }

  bool get isActive =>
      this == DownloadStatus.downloading ||
      this == DownloadStatus.processing ||
      this == DownloadStatus.verifying ||
      this == DownloadStatus.fetchingMetadata;

  bool get isFinished =>
      this == DownloadStatus.completed ||
      this == DownloadStatus.skipped ||
      this == DownloadStatus.failed ||
      this == DownloadStatus.canceled;
}

class DownloadJob extends Equatable {
  final String id;
  final String url;
  final String title;
  final String? thumbnailUrl;
  final String? channel;
  final int? durationSeconds;
  final DownloadStatus status;
  final double progress; // 0.0 to 1.0
  final int? downloadedBytes;
  final int? totalBytes;
  final double? speedBytesPerSec;
  final int? etaSeconds;
  final Preset preset;
  final String outputPath;
  final List<String> outputPaths;
  final String? error;
  final String? errorCode;
  final DateTime createdAt;
  final String? playlistId;
  final int? playlistIndex;

  // Advanced Optional Features
  final bool embedMetadata;
  final bool embedThumbnail;
  final bool embedSubtitles;
  final bool burnSubtitles;
  final String? subtitleLanguages;
  final bool sponsorblockRemove;
  final String? downloadSection;
  final int concurrentFragments;
  final String? browserCookies;
  final bool splitChapters;
  final String? rateLimit;
  final String? downloadArchive;
  final bool concatPlaylist;
  final String? customFormatSelector;
  final bool audioMultiStreams;
  final String? selectedAudioLanguage;
  final String? playlistItems;
  final String? matchFilters;
  final int extractorRepairAttempts;

  const DownloadJob({
    required this.id,
    required this.url,
    required this.title,
    this.thumbnailUrl,
    this.channel,
    this.durationSeconds,
    this.status = DownloadStatus.queued,
    this.progress = 0.0,
    this.downloadedBytes,
    this.totalBytes,
    this.speedBytesPerSec,
    this.etaSeconds,
    required this.preset,
    required this.outputPath,
    this.outputPaths = const [],
    this.error,
    this.errorCode,
    required this.createdAt,
    this.playlistId,
    this.playlistIndex,
    this.embedMetadata = true,
    this.embedThumbnail = true,
    this.embedSubtitles = false,
    this.burnSubtitles = false,
    this.subtitleLanguages = 'es,en',
    this.sponsorblockRemove = false,
    this.downloadSection,
    this.concurrentFragments = 4,
    this.browserCookies,
    this.splitChapters = false,
    this.rateLimit,
    this.downloadArchive,
    this.concatPlaylist = false,
    this.customFormatSelector,
    this.audioMultiStreams = false,
    this.selectedAudioLanguage,
    this.playlistItems,
    this.matchFilters,
    this.extractorRepairAttempts = 0,
  });

  String get formattedSpeed {
    if (speedBytesPerSec == null || speedBytesPerSec! <= 0) return '-- MB/s';
    final mbps = speedBytesPerSec! / (1024 * 1024);
    if (mbps >= 1.0) {
      return '${mbps.toStringAsFixed(1)} MB/s';
    } else {
      final kbps = speedBytesPerSec! / 1024;
      return '${kbps.toStringAsFixed(0)} KB/s';
    }
  }

  String get formattedEta {
    if (etaSeconds == null || etaSeconds! <= 0) return '--:--';
    final d = Duration(seconds: etaSeconds!);
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    final h = d.inHours;
    if (h > 0) return '$h:$m:$s';
    return '$m:$s';
  }

  String get formattedPercent {
    final p = (progress * 100).clamp(0, 100);
    return '${p.toStringAsFixed(0)}%';
  }

  DownloadJob copyWith({
    String? title,
    String? thumbnailUrl,
    String? channel,
    int? durationSeconds,
    DownloadStatus? status,
    double? progress,
    int? downloadedBytes,
    int? totalBytes,
    double? speedBytesPerSec,
    int? etaSeconds,
    Preset? preset,
    String? outputPath,
    List<String>? outputPaths,
    String? error,
    String? errorCode,
    bool clearError = false,
    bool? embedMetadata,
    bool? embedThumbnail,
    bool? embedSubtitles,
    bool? burnSubtitles,
    String? subtitleLanguages,
    bool? sponsorblockRemove,
    String? downloadSection,
    int? concurrentFragments,
    String? browserCookies,
    bool? splitChapters,
    String? rateLimit,
    String? downloadArchive,
    bool? concatPlaylist,
    String? customFormatSelector,
    bool? audioMultiStreams,
    String? selectedAudioLanguage,
    String? playlistItems,
    String? matchFilters,
    int? extractorRepairAttempts,
  }) {
    return DownloadJob(
      id: id,
      url: url,
      title: title ?? this.title,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      channel: channel ?? this.channel,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      downloadedBytes: downloadedBytes ?? this.downloadedBytes,
      totalBytes: totalBytes ?? this.totalBytes,
      speedBytesPerSec: speedBytesPerSec ?? this.speedBytesPerSec,
      etaSeconds: etaSeconds ?? this.etaSeconds,
      preset: preset ?? this.preset,
      outputPath: outputPath ?? this.outputPath,
      outputPaths: outputPaths ?? this.outputPaths,
      error: clearError ? null : (error ?? this.error),
      errorCode: clearError ? null : (errorCode ?? this.errorCode),
      createdAt: createdAt,
      playlistId: playlistId,
      playlistIndex: playlistIndex,
      embedMetadata: embedMetadata ?? this.embedMetadata,
      embedThumbnail: embedThumbnail ?? this.embedThumbnail,
      embedSubtitles: embedSubtitles ?? this.embedSubtitles,
      burnSubtitles: burnSubtitles ?? this.burnSubtitles,
      subtitleLanguages: subtitleLanguages ?? this.subtitleLanguages,
      sponsorblockRemove: sponsorblockRemove ?? this.sponsorblockRemove,
      downloadSection: downloadSection ?? this.downloadSection,
      concurrentFragments: concurrentFragments ?? this.concurrentFragments,
      browserCookies: browserCookies ?? this.browserCookies,
      splitChapters: splitChapters ?? this.splitChapters,
      rateLimit: rateLimit ?? this.rateLimit,
      downloadArchive: downloadArchive ?? this.downloadArchive,
      concatPlaylist: concatPlaylist ?? this.concatPlaylist,
      customFormatSelector: customFormatSelector ?? this.customFormatSelector,
      audioMultiStreams: audioMultiStreams ?? this.audioMultiStreams,
      selectedAudioLanguage:
          selectedAudioLanguage ?? this.selectedAudioLanguage,
      playlistItems: playlistItems ?? this.playlistItems,
      matchFilters: matchFilters ?? this.matchFilters,
      extractorRepairAttempts:
          extractorRepairAttempts ?? this.extractorRepairAttempts,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'url': url,
    'title': title,
    'thumbnailUrl': thumbnailUrl,
    'channel': channel,
    'durationSeconds': durationSeconds,
    'status': status.name,
    'progress': progress,
    'downloadedBytes': downloadedBytes,
    'totalBytes': totalBytes,
    'preset': preset.toJson(),
    'outputPath': outputPath,
    'outputPaths': outputPaths,
    'error': error,
    'errorCode': errorCode,
    'createdAt': createdAt.toIso8601String(),
    'playlistId': playlistId,
    'playlistIndex': playlistIndex,
    'embedMetadata': embedMetadata,
    'embedThumbnail': embedThumbnail,
    'embedSubtitles': embedSubtitles,
    'burnSubtitles': burnSubtitles,
    'subtitleLanguages': subtitleLanguages,
    'sponsorblockRemove': sponsorblockRemove,
    'downloadSection': downloadSection,
    'concurrentFragments': concurrentFragments,
    'browserCookies': browserCookies,
    'splitChapters': splitChapters,
    'rateLimit': rateLimit,
    'downloadArchive': downloadArchive,
    'concatPlaylist': concatPlaylist,
    'customFormatSelector': customFormatSelector,
    'audioMultiStreams': audioMultiStreams,
    'selectedAudioLanguage': selectedAudioLanguage,
    'playlistItems': playlistItems,
    'matchFilters': matchFilters,
    'extractorRepairAttempts': extractorRepairAttempts,
  };

  factory DownloadJob.fromJson(Map<String, dynamic> json) {
    final rawStatusStr = json['status'] as String? ?? 'queued';
    DownloadStatus status;
    try {
      status = DownloadStatus.values.byName(rawStatusStr);
    } catch (_) {
      status = DownloadStatus.queued;
    }

    if (status.isActive || status == DownloadStatus.queued) {
      status = DownloadStatus.paused;
    }

    Preset preset;
    if (json['preset'] is Map<String, dynamic>) {
      preset = Preset.fromJson(json['preset'] as Map<String, dynamic>);
    } else {
      preset = Preset.videoCompatibility1080p;
    }

    DateTime createdAt;
    try {
      createdAt = DateTime.parse(json['createdAt'] as String);
    } catch (_) {
      createdAt = DateTime.now();
    }

    return DownloadJob(
      id: json['id'] as String? ?? DownloadJobId.create(),
      url: json['url'] as String? ?? '',
      title: json['title'] as String? ?? 'Descarga',
      thumbnailUrl: json['thumbnailUrl'] as String?,
      channel: json['channel'] as String?,
      durationSeconds: json['durationSeconds'] as int?,
      status: status,
      progress:
          (json['progress'] as num?)?.toDouble() ??
          (status == DownloadStatus.completed ||
                  status == DownloadStatus.skipped
              ? 1.0
              : 0.0),
      downloadedBytes: json['downloadedBytes'] as int?,
      totalBytes: json['totalBytes'] as int?,
      preset: preset,
      outputPath: json['outputPath'] as String? ?? '',
      outputPaths: (json['outputPaths'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(),
      error: json['error'] as String?,
      errorCode: json['errorCode'] as String?,
      createdAt: createdAt,
      playlistId: json['playlistId'] as String?,
      playlistIndex: json['playlistIndex'] as int?,
      embedMetadata: json['embedMetadata'] as bool? ?? true,
      embedThumbnail: json['embedThumbnail'] as bool? ?? true,
      embedSubtitles: json['embedSubtitles'] as bool? ?? false,
      burnSubtitles: json['burnSubtitles'] as bool? ?? false,
      subtitleLanguages: json['subtitleLanguages'] as String? ?? 'es,en',
      sponsorblockRemove: json['sponsorblockRemove'] as bool? ?? false,
      downloadSection: json['downloadSection'] as String?,
      concurrentFragments: json['concurrentFragments'] as int? ?? 4,
      browserCookies: json['browserCookies'] as String?,
      splitChapters: json['splitChapters'] as bool? ?? false,
      rateLimit: json['rateLimit'] as String?,
      downloadArchive: json['downloadArchive'] as String?,
      concatPlaylist: json['concatPlaylist'] as bool? ?? false,
      customFormatSelector: json['customFormatSelector'] as String?,
      audioMultiStreams: json['audioMultiStreams'] as bool? ?? false,
      selectedAudioLanguage: json['selectedAudioLanguage'] as String?,
      playlistItems: json['playlistItems'] as String?,
      matchFilters: json['matchFilters'] as String?,
      extractorRepairAttempts: json['extractorRepairAttempts'] as int? ?? 0,
    );
  }

  @override
  List<Object?> get props => [
    id,
    url,
    title,
    thumbnailUrl,
    channel,
    durationSeconds,
    status,
    progress,
    downloadedBytes,
    totalBytes,
    speedBytesPerSec,
    etaSeconds,
    preset,
    outputPath,
    outputPaths,
    error,
    errorCode,
    createdAt,
    playlistId,
    playlistIndex,
    embedMetadata,
    embedThumbnail,
    embedSubtitles,
    burnSubtitles,
    subtitleLanguages,
    sponsorblockRemove,
    downloadSection,
    concurrentFragments,
    browserCookies,
    splitChapters,
    rateLimit,
    downloadArchive,
    concatPlaylist,
    customFormatSelector,
    audioMultiStreams,
    selectedAudioLanguage,
    playlistItems,
    matchFilters,
    extractorRepairAttempts,
  ];
}
