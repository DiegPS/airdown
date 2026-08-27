import 'package:equatable/equatable.dart';
import 'package:path/path.dart' as p;

import '../components/component_models.dart';

enum PresetType { video, audio }

enum VideoQuality {
  ultra4k(2160, '4K Ultra HD (2160p)'),
  quad1440p(1440, '2K QHD (1440p)'),
  fullHd1080p(1080, 'Full HD (1080p)'),
  hd720p(720, 'HD (720p)'),
  sd480p(480, 'SD (480p)');

  final int height;
  final String label;
  const VideoQuality(this.height, this.label);
}

enum VideoCompatibility {
  bestCompatibility(
    'MP4 (H.264 / AAC) - Máxima compatibilidad con reproductores',
  ),
  bestQuality(
    'Máxima calidad (AV1 / VP9 / Opus) - Mejor compresión y fidelidad',
  ),
  smallerSize('Menor tamaño - Ahorro de espacio');

  final String description;
  const VideoCompatibility(this.description);
}

class Preset extends Equatable {
  final String id;
  final String label;
  final PresetType type;
  final VideoQuality? videoQuality;
  final VideoCompatibility? compatibility;
  final String containerExtension;
  final String? audioCodec;
  final bool preserveOriginalExtension;

  const Preset({
    required this.id,
    required this.label,
    required this.type,
    this.videoQuality,
    this.compatibility,
    required this.containerExtension,
    this.audioCodec,
    this.preserveOriginalExtension = false,
  });

  static const videoBestQuality4K = Preset(
    id: 'video_4k_best',
    label: '4K Máxima Calidad',
    type: PresetType.video,
    videoQuality: VideoQuality.ultra4k,
    compatibility: VideoCompatibility.bestQuality,
    containerExtension: 'mkv',
  );

  static const videoBestQuality1440p = Preset(
    id: 'video_1440p_best',
    label: '2K (1440p) Máxima Calidad',
    type: PresetType.video,
    videoQuality: VideoQuality.quad1440p,
    compatibility: VideoCompatibility.bestQuality,
    containerExtension: 'mkv',
  );

  static const videoCompatibility1080p = Preset(
    id: 'video_1080p_mp4',
    label: '1080p Full HD (MP4)',
    type: PresetType.video,
    videoQuality: VideoQuality.fullHd1080p,
    compatibility: VideoCompatibility.bestCompatibility,
    containerExtension: 'mp4',
  );

  static const videoCompatibility720p = Preset(
    id: 'video_720p_mp4',
    label: '720p HD (MP4)',
    type: PresetType.video,
    videoQuality: VideoQuality.hd720p,
    compatibility: VideoCompatibility.bestCompatibility,
    containerExtension: 'mp4',
  );

  static const videoCompact480p = Preset(
    id: 'video_480p_mp4',
    label: '480p Ligero (MP4)',
    type: PresetType.video,
    videoQuality: VideoQuality.sd480p,
    compatibility: VideoCompatibility.smallerSize,
    containerExtension: 'mp4',
  );

  static const audioMp3 = Preset(
    id: 'audio_mp3',
    label: 'Audio MP3 (320 kbps)',
    type: PresetType.audio,
    containerExtension: 'mp3',
    audioCodec: 'mp3',
  );

  static const audioM4a = Preset(
    id: 'audio_m4a',
    label: 'Audio M4A (AAC Alta Calidad)',
    type: PresetType.audio,
    containerExtension: 'm4a',
    audioCodec: 'm4a',
  );

  static const audioOpus = Preset(
    id: 'audio_opus',
    label: 'Audio Opus (Voz / Calidad Pura)',
    type: PresetType.audio,
    containerExtension: 'opus',
    audioCodec: 'opus',
  );

  static const audioBestOriginal = Preset(
    id: 'audio_original',
    label: 'Audio Original Sin Conversión',
    type: PresetType.audio,
    containerExtension: 'source',
    preserveOriginalExtension: true,
  );

  static const List<Preset> standardPresets = [
    videoCompatibility1080p,
    videoBestQuality4K,
    videoBestQuality1440p,
    videoCompatibility720p,
    videoCompact480p,
    audioMp3,
    audioM4a,
    audioOpus,
    audioBestOriginal,
  ];

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'type': type.name,
    'videoQuality': videoQuality?.name,
    'compatibility': compatibility?.name,
    'containerExtension': containerExtension,
    'audioCodec': audioCodec,
    'preserveOriginalExtension': preserveOriginalExtension,
  };

  factory Preset.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String?;
    final standard = standardPresets.where((p) => p.id == id).firstOrNull;
    if (standard != null) return standard;

    return Preset(
      id: id ?? 'custom_preset',
      label: json['label'] as String? ?? 'Personalizado',
      type: json['type'] == 'audio' ? PresetType.audio : PresetType.video,
      videoQuality: json['videoQuality'] != null
          ? VideoQuality.values
                .where((v) => v.name == json['videoQuality'])
                .firstOrNull
          : null,
      compatibility: json['compatibility'] != null
          ? VideoCompatibility.values
                .where((c) => c.name == json['compatibility'])
                .firstOrNull
          : null,
      containerExtension: json['containerExtension'] as String? ?? 'mp4',
      audioCodec: json['audioCodec'] as String?,
      preserveOriginalExtension:
          json['preserveOriginalExtension'] as bool? ?? false,
    );
  }

  @override
  List<Object?> get props => [
    id,
    label,
    type,
    videoQuality,
    compatibility,
    containerExtension,
    audioCodec,
    preserveOriginalExtension,
  ];
}

class DownloadRecipe extends Equatable {
  final String id;
  final String name;
  final Preset preset;
  final bool embedThumbnail;
  final bool embedMetadata;
  final bool embedSubtitles;
  final String? subtitleLanguage;

  const DownloadRecipe({
    required this.id,
    required this.name,
    required this.preset,
    this.embedThumbnail = false,
    this.embedMetadata = true,
    this.embedSubtitles = false,
    this.subtitleLanguage = 'es,en',
  });

  static const standardRecipes = [
    DownloadRecipe(
      id: 'rec_default_video',
      name: 'Video Estándar (1080p MP4)',
      preset: Preset.videoCompatibility1080p,
      embedMetadata: true,
      embedThumbnail: true,
    ),
    DownloadRecipe(
      id: 'rec_music',
      name: 'Música MP3 con Carátula',
      preset: Preset.audioMp3,
      embedMetadata: true,
      embedThumbnail: true,
    ),
    DownloadRecipe(
      id: 'rec_max_quality',
      name: 'Máxima Calidad (4K)',
      preset: Preset.videoBestQuality4K,
      embedMetadata: true,
      embedThumbnail: true,
    ),
  ];

  @override
  List<Object?> get props => [
    id,
    name,
    preset,
    embedThumbnail,
    embedMetadata,
    embedSubtitles,
    subtitleLanguage,
  ];
}

class PresetEngine {
  const PresetEngine();

  String buildFormatSelector(Preset preset) {
    if (preset.type == PresetType.audio) {
      return 'bestaudio/best';
    }

    final height = preset.videoQuality?.height ?? 1080;

    if (preset.compatibility == VideoCompatibility.bestCompatibility) {
      // Prioritize H.264 (mp4) + AAC (m4a) for universal compatibility
      return 'bv*[height<=$height][vcodec^=avc1]+ba[acodec^=mp4a]/bv*[height<=$height][vcodec^=h264]+ba[acodec^=aac]/b[height<=$height][ext=mp4][vcodec^=avc1]';
    }

    // Best quality (VP9 / AV1 / Opus)
    return 'bv*[height<=$height]+ba/b[height<=$height]/bv*+ba/b';
  }

  List<String> buildYtDlpArguments(
    Preset preset, {
    required String outputPath,
    String? ffmpegLocation,
    String? denoLocation,
    bool embedMetadata = false,
    bool embedThumbnail = false,
    bool embedSubtitles = false,
    String? subtitleLanguages,
    bool sponsorblockRemove = false,
    String? downloadSection,
    int concurrentFragments = 1,
    String? browserCookies,
    bool splitChapters = false,
    bool burnSubtitles = false,
    String? rateLimit,
    String? downloadArchive,
    bool concatPlaylist = false,
    String? customFormatSelector,
    bool audioMultiStreams = false,
    String? selectedAudioLanguage,
    String? playlistItems,
    String? matchFilters,
  }) {
    String formatStr;
    if (audioMultiStreams) {
      formatStr = 'bv*+mergeall[vcodec=none]';
    } else if (customFormatSelector != null &&
        customFormatSelector.trim().isNotEmpty) {
      formatStr = customFormatSelector.trim();
    } else if (selectedAudioLanguage != null &&
        selectedAudioLanguage.isNotEmpty &&
        selectedAudioLanguage != 'default') {
      final height = preset.videoQuality?.height ?? 1080;
      formatStr =
          'bv*[height<=$height]+ba[language=$selectedAudioLanguage]/bv*[height<=$height]+ba/b[height<=$height]';
    } else {
      formatStr = buildFormatSelector(preset);
    }

    final outputArguments = concatPlaylist
        ? <String>[
            '-o',
            p.join(
              p.dirname(outputPath),
              '.airdown_concat_%(playlist_index)03d_%(id)s.%(ext)s',
            ),
            '-o',
            'pl_video:$outputPath',
          ]
        : <String>['-o', outputPath];

    final List<String> args = [
      '-f',
      formatStr,
      ...outputArguments,
      if (!concatPlaylist && playlistItems == null) '--no-playlist',
      '--newline',
      '--progress',
      '--progress-template',
      '%(progress.downloaded_bytes)s/%(progress.total_bytes)s|%(progress.speed)s|%(progress.eta)s|%(progress._percent_str)s',
      '--print',
      'after_move:__AIRDOWN_FILE__%(filepath)s',
    ];

    if (ffmpegLocation != null && ffmpegLocation.isNotEmpty) {
      args.addAll(['--ffmpeg-location', ffmpegLocation]);
    }

    if (denoLocation != null && denoLocation.isNotEmpty) {
      args.addAll(['--js-runtimes', 'deno:$denoLocation']);
    }

    if (concurrentFragments > 1) {
      args.addAll(['-N', '$concurrentFragments']);
    }

    if (rateLimit != null && rateLimit.isNotEmpty && rateLimit != 'none') {
      args.addAll(['-r', rateLimit]);
    }

    if (downloadArchive != null && downloadArchive.isNotEmpty) {
      args.addAll(['--download-archive', downloadArchive]);
    }

    if (playlistItems != null && playlistItems.trim().isNotEmpty) {
      args.addAll(['-I', playlistItems.trim()]);
    }

    if (matchFilters != null && matchFilters.trim().isNotEmpty) {
      args.addAll(['--match-filters', matchFilters.trim()]);
    }

    if (audioMultiStreams) {
      args.add('--audio-multistreams');
    }

    if (splitChapters) {
      args.add('--split-chapters');
      final chapterDirectory = buildChapterOutputDirectory(outputPath);
      args.addAll([
        '-o',
        'chapter:${p.join(chapterDirectory, '%(section_number)03d - %(section_title)s.%(ext)s')}',
      ]);
    }

    if (concatPlaylist) {
      args.addAll(['--concat-playlist', 'always']);
    }

    if (embedMetadata) {
      args.add('--embed-metadata');
    }

    if (embedThumbnail) {
      args.add('--embed-thumbnail');
    }

    if (embedSubtitles || burnSubtitles) {
      args.addAll(['--write-subs', '--write-auto-subs']);
      if (embedSubtitles && !burnSubtitles) {
        args.add('--embed-subs');
      } else if (burnSubtitles) {
        args.addAll(['--sub-format', 'srt/best', '--convert-subs', 'srt']);
      }
      if (subtitleLanguages != null && subtitleLanguages.isNotEmpty) {
        args.addAll(['--sub-langs', subtitleLanguages]);
      }
    }

    if (sponsorblockRemove) {
      args.addAll(['--sponsorblock-remove', 'sponsor,intro,outro,selfpromo']);
    }

    if (downloadSection != null && downloadSection.trim().isNotEmpty) {
      args.addAll(['--download-sections', downloadSection.trim()]);
    }

    if (browserCookies != null &&
        browserCookies.isNotEmpty &&
        browserCookies != 'none') {
      args.addAll(['--cookies-from-browser', browserCookies]);
    }

    if (preset.type == PresetType.audio) {
      args.add('-x');
      if (preset.audioCodec != null && preset.audioCodec!.isNotEmpty) {
        args.addAll(['--audio-format', preset.audioCodec!]);
        args.addAll([
          '--audio-quality',
          preset.audioCodec == 'mp3' ? '320K' : '0',
        ]);
      }
    } else {
      final ext = audioMultiStreams ? 'mkv' : preset.containerExtension;
      args.addAll(['--merge-output-format', ext]);
    }

    return args;
  }

  String buildChapterOutputDirectory(String outputPath) {
    final baseName = p.basenameWithoutExtension(outputPath);
    return p.join(p.dirname(outputPath), '$baseName - Chapters');
  }

  List<String> buildRecipeArguments(
    DownloadRecipe recipe, {
    required String outputPath,
    String? ffmpegLocation,
  }) {
    return buildYtDlpArguments(
      recipe.preset,
      outputPath: outputPath,
      ffmpegLocation: ffmpegLocation,
      embedMetadata: recipe.embedMetadata,
      embedThumbnail: recipe.embedThumbnail,
      embedSubtitles: recipe.embedSubtitles,
      subtitleLanguages: recipe.subtitleLanguage,
    );
  }

  Set<CapabilityRequirement> getRequiredCapabilities(
    Preset preset, {
    bool embedSubtitles = false,
    bool sponsorblockRemove = false,
  }) {
    final Set<CapabilityRequirement> reqs = {
      CapabilityRequirement.downloadEngine,
    };

    if (embedSubtitles || sponsorblockRemove) {
      reqs.add(CapabilityRequirement.mediaTools);
    }

    if (preset.type == PresetType.audio) {
      if (preset.audioCodec != null) {
        reqs.add(CapabilityRequirement.mediaTools);
      }
    } else {
      if ((preset.videoQuality?.height ?? 0) >= 480 ||
          preset.compatibility == VideoCompatibility.bestQuality ||
          preset.compatibility == VideoCompatibility.bestCompatibility) {
        reqs.add(CapabilityRequirement.mediaTools);
      }
    }

    return reqs;
  }
}
