import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path/path.dart' as p;

import '../core/components/component_manager.dart';
import '../core/components/component_models.dart';
import '../core/downloader/download_job.dart';
import '../core/downloader/download_queue_service.dart';
import '../core/downloader/extractor_provider.dart';
import '../core/downloader/media_info.dart';
import '../core/downloader/preset_engine.dart';

class CapabilityPromptData extends Equatable {
  final List<ComponentType> missingComponents;
  final MediaInfo mediaInfo;
  final Preset preset;
  final String outputDir;
  final List<PlaylistEntry>? playlistEntries;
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

  const CapabilityPromptData({
    required this.missingComponents,
    required this.mediaInfo,
    required this.preset,
    required this.outputDir,
    this.playlistEntries,
    this.embedSubtitles = false,
    this.burnSubtitles = false,
    this.subtitleLanguages,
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
  });

  @override
  List<Object?> get props => [
    missingComponents,
    mediaInfo,
    preset,
    outputDir,
    playlistEntries,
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
  ];
}

class InspectionCapabilityPrompt extends Equatable {
  final String url;
  final List<ComponentType> missingComponents;

  const InspectionCapabilityPrompt({
    required this.url,
    required this.missingComponents,
  });

  @override
  List<Object?> get props => [url, missingComponents];
}

class DownloadState extends Equatable {
  final List<DownloadJob> jobs;
  final MediaInfo? inspectedMedia;
  final bool isInspecting;
  final String? inspectError;
  final CapabilityPromptData? pendingCapabilityPrompt;
  final InspectionCapabilityPrompt? pendingInspectionPrompt;

  const DownloadState({
    required this.jobs,
    this.inspectedMedia,
    this.isInspecting = false,
    this.inspectError,
    this.pendingCapabilityPrompt,
    this.pendingInspectionPrompt,
  });

  int get activeCount => jobs.where((j) => j.status.isActive).length;
  int get queuedCount =>
      jobs.where((j) => j.status == DownloadStatus.queued).length;
  int get completedCount =>
      jobs.where((j) => j.status == DownloadStatus.completed).length;

  DownloadState copyWith({
    List<DownloadJob>? jobs,
    MediaInfo? inspectedMedia,
    bool? isInspecting,
    String? inspectError,
    CapabilityPromptData? pendingCapabilityPrompt,
    InspectionCapabilityPrompt? pendingInspectionPrompt,
    bool clearInspectedMedia = false,
    bool clearInspectError = false,
    bool clearCapabilityPrompt = false,
    bool clearInspectionPrompt = false,
  }) {
    return DownloadState(
      jobs: jobs ?? this.jobs,
      inspectedMedia: clearInspectedMedia
          ? null
          : (inspectedMedia ?? this.inspectedMedia),
      isInspecting: isInspecting ?? this.isInspecting,
      inspectError: clearInspectError
          ? null
          : (inspectError ?? this.inspectError),
      pendingCapabilityPrompt: clearCapabilityPrompt
          ? null
          : (pendingCapabilityPrompt ?? this.pendingCapabilityPrompt),
      pendingInspectionPrompt: clearInspectionPrompt
          ? null
          : (pendingInspectionPrompt ?? this.pendingInspectionPrompt),
    );
  }

  @override
  List<Object?> get props => [
    jobs,
    inspectedMedia,
    isInspecting,
    inspectError,
    pendingCapabilityPrompt,
    pendingInspectionPrompt,
  ];
}

class DownloadCubit extends Cubit<DownloadState> {
  final ExtractorProvider extractorProvider;
  final ComponentManager componentManager;
  final DownloadQueueService queueService;
  final PresetEngine presetEngine;

  StreamSubscription<List<DownloadJob>>? _jobsSubscription;

  DownloadCubit({
    required this.extractorProvider,
    required this.componentManager,
    required this.queueService,
    this.presetEngine = const PresetEngine(),
  }) : super(DownloadState(jobs: queueService.jobs)) {
    _jobsSubscription = queueService.jobsStream.listen((updatedJobs) {
      emit(state.copyWith(jobs: updatedJobs));
    });
  }

  Future<void> inspectUrl(String url) async {
    final cleanUrl = url.trim();
    if (cleanUrl.isEmpty) return;

    final missing = await componentManager.checkMissingRequirements({
      CapabilityRequirement.downloadEngine,
    });
    if (missing.isNotEmpty) {
      emit(
        state.copyWith(
          isInspecting: false,
          clearInspectError: true,
          pendingInspectionPrompt: InspectionCapabilityPrompt(
            url: cleanUrl,
            missingComponents: missing,
          ),
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        isInspecting: true,
        clearInspectError: true,
        clearInspectedMedia: true,
        clearInspectionPrompt: true,
      ),
    );

    try {
      final info = await extractorProvider.fetchMediaInfo(cleanUrl);
      emit(state.copyWith(inspectedMedia: info, isInspecting: false));
    } catch (e) {
      emit(
        state.copyWith(
          isInspecting: false,
          inspectError: e.toString().replaceFirst(RegExp(r'^[^:]+:\s*'), ''),
        ),
      );
    }
  }

  Future<void> proceedAfterInspectionCapabilityInstall() async {
    final prompt = state.pendingInspectionPrompt;
    if (prompt == null) return;
    final missing = await componentManager.checkMissingRequirements({
      CapabilityRequirement.downloadEngine,
    });
    if (missing.isNotEmpty) {
      emit(
        state.copyWith(
          pendingInspectionPrompt: InspectionCapabilityPrompt(
            url: prompt.url,
            missingComponents: missing,
          ),
          inspectError: 'No se pudo instalar el motor necesario para inspeccionar el enlace.',
        ),
      );
      return;
    }
    emit(state.copyWith(clearInspectionPrompt: true));
    await inspectUrl(prompt.url);
  }

  void dismissInspectionCapabilityPrompt() {
    emit(state.copyWith(clearInspectionPrompt: true));
  }

  void clearInspectedMedia() {
    emit(state.copyWith(clearInspectedMedia: true, clearInspectError: true));
  }

  Future<bool> requestDownload({
    required MediaInfo mediaInfo,
    required Preset preset,
    required String outputDir,
    bool embedSubtitles = false,
    bool burnSubtitles = false,
    String? subtitleLanguages,
    bool sponsorblockRemove = false,
    String? downloadSection,
    int concurrentFragments = 4,
    String? browserCookies,
    bool splitChapters = false,
    String? rateLimit,
    String? downloadArchive,
    bool concatPlaylist = false,
    String? customFormatSelector,
    bool audioMultiStreams = false,
    String? selectedAudioLanguage,
    String? playlistItems,
    String? matchFilters,
  }) async {
    final requiredCaps = presetEngine.getRequiredCapabilities(
      preset,
      embedSubtitles: embedSubtitles || burnSubtitles,
      sponsorblockRemove: sponsorblockRemove,
    );
    final missing = await componentManager.checkMissingRequirements(
      requiredCaps,
    );

    if (missing.isNotEmpty) {
      emit(
        state.copyWith(
          pendingCapabilityPrompt: CapabilityPromptData(
            missingComponents: missing,
            mediaInfo: mediaInfo,
            preset: preset,
            outputDir: outputDir,
            embedSubtitles: embedSubtitles,
            burnSubtitles: burnSubtitles,
            subtitleLanguages: subtitleLanguages,
            sponsorblockRemove: sponsorblockRemove,
            downloadSection: downloadSection,
            concurrentFragments: concurrentFragments,
            browserCookies: browserCookies,
            splitChapters: splitChapters,
            rateLimit: rateLimit,
            downloadArchive: downloadArchive,
            concatPlaylist: concatPlaylist,
            customFormatSelector: customFormatSelector,
            audioMultiStreams: audioMultiStreams,
            selectedAudioLanguage: selectedAudioLanguage,
            playlistItems: playlistItems,
            matchFilters: matchFilters,
          ),
        ),
      );
      return false;
    }

    _enqueueSingleJob(
      mediaInfo,
      preset,
      outputDir,
      embedSubtitles: embedSubtitles,
      burnSubtitles: burnSubtitles,
      subtitleLanguages: subtitleLanguages,
      sponsorblockRemove: sponsorblockRemove,
      downloadSection: downloadSection,
      concurrentFragments: concurrentFragments,
      browserCookies: browserCookies,
      splitChapters: splitChapters,
      rateLimit: rateLimit,
      downloadArchive: downloadArchive,
      concatPlaylist: concatPlaylist,
      customFormatSelector: customFormatSelector,
      audioMultiStreams: audioMultiStreams,
      selectedAudioLanguage: selectedAudioLanguage,
      playlistItems: playlistItems,
      matchFilters: matchFilters,
    );
    return true;
  }

  Future<bool> requestPlaylistDownload({
    required MediaInfo mediaInfo,
    required List<PlaylistEntry> selectedEntries,
    required Preset preset,
    required String outputDir,
    bool embedSubtitles = false,
    bool burnSubtitles = false,
    String? subtitleLanguages,
    bool sponsorblockRemove = false,
    int concurrentFragments = 4,
    String? browserCookies,
    String? rateLimit,
    String? downloadArchive,
    bool concatPlaylist = false,
    String? customFormatSelector,
    bool audioMultiStreams = false,
    String? selectedAudioLanguage,
    String? playlistItems,
    String? matchFilters,
  }) async {
    final requiredCaps = presetEngine.getRequiredCapabilities(
      preset,
      embedSubtitles: embedSubtitles || burnSubtitles,
      sponsorblockRemove: sponsorblockRemove,
    );
    final missing = await componentManager.checkMissingRequirements(
      requiredCaps,
    );

    if (missing.isNotEmpty) {
      emit(
        state.copyWith(
          pendingCapabilityPrompt: CapabilityPromptData(
            missingComponents: missing,
            mediaInfo: mediaInfo,
            preset: preset,
            outputDir: outputDir,
            playlistEntries: selectedEntries,
            embedSubtitles: embedSubtitles,
            burnSubtitles: burnSubtitles,
            subtitleLanguages: subtitleLanguages,
            sponsorblockRemove: sponsorblockRemove,
            concurrentFragments: concurrentFragments,
            browserCookies: browserCookies,
            rateLimit: rateLimit,
            downloadArchive: downloadArchive,
            concatPlaylist: concatPlaylist,
            customFormatSelector: customFormatSelector,
            audioMultiStreams: audioMultiStreams,
            selectedAudioLanguage: selectedAudioLanguage,
            playlistItems: playlistItems,
            matchFilters: matchFilters,
          ),
        ),
      );
      return false;
    }

    _enqueuePlaylistJobs(
      mediaInfo,
      selectedEntries,
      preset,
      outputDir,
      embedSubtitles: embedSubtitles,
      burnSubtitles: burnSubtitles,
      subtitleLanguages: subtitleLanguages,
      sponsorblockRemove: sponsorblockRemove,
      concurrentFragments: concurrentFragments,
      browserCookies: browserCookies,
      rateLimit: rateLimit,
      downloadArchive: downloadArchive,
      concatPlaylist: concatPlaylist,
      customFormatSelector: customFormatSelector,
      audioMultiStreams: audioMultiStreams,
      selectedAudioLanguage: selectedAudioLanguage,
      playlistItems: playlistItems,
      matchFilters: matchFilters,
    );
    return true;
  }

  void proceedAfterCapabilityInstall() {
    final prompt = state.pendingCapabilityPrompt;
    if (prompt == null) return;

    emit(state.copyWith(clearCapabilityPrompt: true));

    if (prompt.playlistEntries != null && prompt.playlistEntries!.isNotEmpty) {
      _enqueuePlaylistJobs(
        prompt.mediaInfo,
        prompt.playlistEntries!,
        prompt.preset,
        prompt.outputDir,
        embedSubtitles: prompt.embedSubtitles,
        burnSubtitles: prompt.burnSubtitles,
        subtitleLanguages: prompt.subtitleLanguages,
        sponsorblockRemove: prompt.sponsorblockRemove,
        concurrentFragments: prompt.concurrentFragments,
        browserCookies: prompt.browserCookies,
        rateLimit: prompt.rateLimit,
        downloadArchive: prompt.downloadArchive,
        concatPlaylist: prompt.concatPlaylist,
        customFormatSelector: prompt.customFormatSelector,
        audioMultiStreams: prompt.audioMultiStreams,
        selectedAudioLanguage: prompt.selectedAudioLanguage,
        playlistItems: prompt.playlistItems,
        matchFilters: prompt.matchFilters,
      );
    } else {
      _enqueueSingleJob(
        prompt.mediaInfo,
        prompt.preset,
        prompt.outputDir,
        embedSubtitles: prompt.embedSubtitles,
        burnSubtitles: prompt.burnSubtitles,
        subtitleLanguages: prompt.subtitleLanguages,
        sponsorblockRemove: prompt.sponsorblockRemove,
        downloadSection: prompt.downloadSection,
        concurrentFragments: prompt.concurrentFragments,
        browserCookies: prompt.browserCookies,
        splitChapters: prompt.splitChapters,
        rateLimit: prompt.rateLimit,
        downloadArchive: prompt.downloadArchive,
        concatPlaylist: prompt.concatPlaylist,
        customFormatSelector: prompt.customFormatSelector,
        audioMultiStreams: prompt.audioMultiStreams,
        selectedAudioLanguage: prompt.selectedAudioLanguage,
        playlistItems: prompt.playlistItems,
        matchFilters: prompt.matchFilters,
      );
    }
  }

  Future<bool> requirementsAreInstalled(
    List<ComponentType> expectedMissing,
  ) async {
    for (final type in expectedMissing) {
      if (!await componentManager.isComponentInstalled(type)) return false;
    }
    return true;
  }

  void dismissCapabilityPrompt() {
    emit(state.copyWith(clearCapabilityPrompt: true));
  }

  void _enqueueSingleJob(
    MediaInfo mediaInfo,
    Preset preset,
    String outputDir, {
    bool embedSubtitles = false,
    bool burnSubtitles = false,
    String? subtitleLanguages,
    bool sponsorblockRemove = false,
    String? downloadSection,
    int concurrentFragments = 4,
    String? browserCookies,
    bool splitChapters = false,
    String? rateLimit,
    String? downloadArchive,
    bool concatPlaylist = false,
    String? customFormatSelector,
    bool audioMultiStreams = false,
    String? selectedAudioLanguage,
    String? playlistItems,
    String? matchFilters,
  }) {
    final sanitizedTitle = _sanitizeFileName(mediaInfo.title);
    final ext = audioMultiStreams ? 'mkv' : preset.containerExtension;
    final fileName = '$sanitizedTitle.$ext';
    final outPath = p.join(outputDir, fileName);

    final job = DownloadJob(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      url: mediaInfo.url,
      title: mediaInfo.title,
      thumbnailUrl: mediaInfo.thumbnail,
      channel: mediaInfo.uploader,
      durationSeconds: mediaInfo.durationSeconds,
      preset: preset,
      outputPath: outPath,
      createdAt: DateTime.now(),
      embedSubtitles: embedSubtitles,
      burnSubtitles: burnSubtitles,
      subtitleLanguages: subtitleLanguages ?? 'es,en',
      sponsorblockRemove: sponsorblockRemove,
      downloadSection: downloadSection,
      concurrentFragments: concurrentFragments,
      browserCookies: browserCookies,
      splitChapters: splitChapters,
      rateLimit: rateLimit,
      downloadArchive: downloadArchive,
      concatPlaylist: concatPlaylist,
      customFormatSelector: customFormatSelector,
      audioMultiStreams: audioMultiStreams,
      selectedAudioLanguage: selectedAudioLanguage,
      playlistItems: playlistItems,
      matchFilters: matchFilters,
    );

    queueService.addJob(job);
    clearInspectedMedia();
  }

  void _enqueuePlaylistJobs(
    MediaInfo playlistMedia,
    List<PlaylistEntry> entries,
    Preset preset,
    String outputDir, {
    bool embedSubtitles = false,
    bool burnSubtitles = false,
    String? subtitleLanguages,
    bool sponsorblockRemove = false,
    int concurrentFragments = 4,
    String? browserCookies,
    String? rateLimit,
    String? downloadArchive,
    bool concatPlaylist = false,
    String? customFormatSelector,
    bool audioMultiStreams = false,
    String? selectedAudioLanguage,
    String? playlistItems,
    String? matchFilters,
  }) {
    final List<DownloadJob> jobsToAdd = [];
    final playlistFolderName = _sanitizeFileName(playlistMedia.title);
    final playlistDir = p.join(outputDir, playlistFolderName);

    for (int i = 0; i < entries.length; i++) {
      final entry = entries[i];
      final itemIndexStr = (i + 1).toString().padLeft(2, '0');
      final sanitizedTitle = _sanitizeFileName(entry.title);
      final ext = audioMultiStreams ? 'mkv' : preset.containerExtension;
      final fileName = '$itemIndexStr - $sanitizedTitle.$ext';
      final outPath = p.join(playlistDir, fileName);

      jobsToAdd.add(
        DownloadJob(
          id: '${DateTime.now().millisecondsSinceEpoch}_$i',
          url: entry.url ?? playlistMedia.url,
          title: entry.title,
          thumbnailUrl: entry.thumbnail ?? playlistMedia.thumbnail,
          channel: entry.uploader ?? playlistMedia.uploader,
          durationSeconds: entry.durationSeconds,
          preset: preset,
          outputPath: outPath,
          createdAt: DateTime.now(),
          playlistId: playlistMedia.id,
          playlistIndex: i + 1,
          embedSubtitles: embedSubtitles,
          burnSubtitles: burnSubtitles,
          subtitleLanguages: subtitleLanguages ?? 'es,en',
          sponsorblockRemove: sponsorblockRemove,
          concurrentFragments: concurrentFragments,
          browserCookies: browserCookies,
          rateLimit: rateLimit,
          downloadArchive: downloadArchive,
          concatPlaylist: concatPlaylist,
          customFormatSelector: customFormatSelector,
          audioMultiStreams: audioMultiStreams,
          selectedAudioLanguage: selectedAudioLanguage,
          playlistItems: playlistItems,
          matchFilters: matchFilters,
        ),
      );
    }

    for (final job in jobsToAdd) {
      queueService.addJob(job);
    }
    clearInspectedMedia();
  }

  Future<void> pauseJob(String jobId) => queueService.pauseJob(jobId);

  void resumeJob(String jobId) {
    queueService.resumeJob(jobId);
  }

  Future<void> cancelJob(String jobId) => queueService.cancelJob(jobId);

  void retryJob(String jobId) {
    queueService.retryJob(jobId);
  }

  Future<void> removeJob(String jobId) => queueService.removeJob(jobId);

  void clearCompleted() {
    queueService.clearCompleted();
  }

  void clearCompletedJobs() {
    queueService.clearCompleted();
  }

  String _sanitizeFileName(String name) {
    return name
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  @override
  Future<void> close() {
    _jobsSubscription?.cancel();
    return super.close();
  }
}
