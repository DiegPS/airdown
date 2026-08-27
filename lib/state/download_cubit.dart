import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path/path.dart' as p;

import '../core/components/component_manager.dart';
import '../core/components/component_models.dart';
import '../core/diagnostics/app_diagnostics.dart';
import '../core/downloader/download_job.dart';
import '../core/downloader/download_output_namer.dart';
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

  const CapabilityPromptData({
    required this.missingComponents,
    required this.mediaInfo,
    required this.preset,
    required this.outputDir,
    this.playlistEntries,
    this.embedMetadata = true,
    this.embedThumbnail = true,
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
  final String? inspectErrorCode;
  final CapabilityPromptData? pendingCapabilityPrompt;
  final InspectionCapabilityPrompt? pendingInspectionPrompt;
  final int historySaveFailureCount;

  const DownloadState({
    required this.jobs,
    this.inspectedMedia,
    this.isInspecting = false,
    this.inspectError,
    this.inspectErrorCode,
    this.pendingCapabilityPrompt,
    this.pendingInspectionPrompt,
    this.historySaveFailureCount = 0,
  });

  int get activeCount => jobs.where((j) => j.status.isActive).length;
  int get queuedCount =>
      jobs.where((j) => j.status == DownloadStatus.queued).length;
  int get completedCount => jobs
      .where(
        (j) =>
            j.status == DownloadStatus.completed ||
            j.status == DownloadStatus.skipped,
      )
      .length;

  DownloadState copyWith({
    List<DownloadJob>? jobs,
    MediaInfo? inspectedMedia,
    bool? isInspecting,
    String? inspectError,
    String? inspectErrorCode,
    CapabilityPromptData? pendingCapabilityPrompt,
    InspectionCapabilityPrompt? pendingInspectionPrompt,
    int? historySaveFailureCount,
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
      inspectErrorCode: clearInspectError
          ? null
          : (inspectErrorCode ?? this.inspectErrorCode),
      pendingCapabilityPrompt: clearCapabilityPrompt
          ? null
          : (pendingCapabilityPrompt ?? this.pendingCapabilityPrompt),
      pendingInspectionPrompt: clearInspectionPrompt
          ? null
          : (pendingInspectionPrompt ?? this.pendingInspectionPrompt),
      historySaveFailureCount:
          historySaveFailureCount ?? this.historySaveFailureCount,
    );
  }

  @override
  List<Object?> get props => [
    jobs,
    inspectedMedia,
    isInspecting,
    inspectError,
    inspectErrorCode,
    pendingCapabilityPrompt,
    pendingInspectionPrompt,
    historySaveFailureCount,
  ];
}

class DownloadCubit extends Cubit<DownloadState> {
  final ExtractorProvider extractorProvider;
  final ComponentManager componentManager;
  final DownloadQueueService queueService;
  final PresetEngine presetEngine;
  final DownloadOutputNamer outputNamer;

  StreamSubscription<List<DownloadJob>>? _jobsSubscription;
  StreamSubscription<Object>? _persistenceErrorsSubscription;
  int _inspectionGeneration = 0;
  bool _enqueueRequestInProgress = false;

  DownloadCubit({
    required this.extractorProvider,
    required this.componentManager,
    required this.queueService,
    this.presetEngine = const PresetEngine(),
    this.outputNamer = const DownloadOutputNamer(),
  }) : super(DownloadState(jobs: queueService.jobs)) {
    _jobsSubscription = queueService.jobsStream.listen((updatedJobs) {
      emit(state.copyWith(jobs: updatedJobs));
    });
    _persistenceErrorsSubscription = queueService.persistenceErrors.listen((_) {
      emit(
        state.copyWith(
          historySaveFailureCount: state.historySaveFailureCount + 1,
        ),
      );
    });
  }

  Future<void> inspectUrl(String url) async {
    final cleanUrl = url.trim();
    if (cleanUrl.isEmpty) return;
    final generation = ++_inspectionGeneration;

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
      if (generation != _inspectionGeneration || isClosed) return;
      emit(state.copyWith(inspectedMedia: info, isInspecting: false));
    } catch (e, stackTrace) {
      if (generation != _inspectionGeneration || isClosed) return;
      if (e is InspectionCancelledException) {
        emit(state.copyWith(isInspecting: false, clearInspectError: true));
        return;
      }
      AppDiagnostics.record(
        'downloads.inspection_failed',
        level: AppDiagnosticLevel.error,
        error: e,
        stackTrace: stackTrace,
      );
      emit(
        state.copyWith(
          isInspecting: false,
          inspectErrorCode: 'inspectionFailed',
        ),
      );
    }
  }

  Future<void> cancelInspection() async {
    _inspectionGeneration++;
    await extractorProvider.cancelInspection();
    if (!isClosed) {
      emit(state.copyWith(isInspecting: false, clearInspectError: true));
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
          inspectErrorCode: 'engineInstallFailed',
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
    bool embedMetadata = true,
    bool embedThumbnail = true,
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
    if (_enqueueRequestInProgress) return false;
    _enqueueRequestInProgress = true;
    try {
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
              embedMetadata: embedMetadata,
              embedThumbnail: embedThumbnail,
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
        embedMetadata: embedMetadata,
        embedThumbnail: embedThumbnail,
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
    } finally {
      _enqueueRequestInProgress = false;
    }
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
    if (_enqueueRequestInProgress) return false;
    _enqueueRequestInProgress = true;
    try {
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

      if (concatPlaylist) {
        _enqueueConcatenatedPlaylistJob(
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
          customFormatSelector: customFormatSelector,
          audioMultiStreams: audioMultiStreams,
          selectedAudioLanguage: selectedAudioLanguage,
          matchFilters: matchFilters,
        );
      } else {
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
          customFormatSelector: customFormatSelector,
          audioMultiStreams: audioMultiStreams,
          selectedAudioLanguage: selectedAudioLanguage,
          playlistItems: playlistItems,
          matchFilters: matchFilters,
        );
      }
      return true;
    } finally {
      _enqueueRequestInProgress = false;
    }
  }

  void proceedAfterCapabilityInstall() {
    final prompt = state.pendingCapabilityPrompt;
    if (prompt == null) return;

    emit(state.copyWith(clearCapabilityPrompt: true));

    if (prompt.playlistEntries != null && prompt.playlistEntries!.isNotEmpty) {
      if (prompt.concatPlaylist) {
        _enqueueConcatenatedPlaylistJob(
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
          customFormatSelector: prompt.customFormatSelector,
          audioMultiStreams: prompt.audioMultiStreams,
          selectedAudioLanguage: prompt.selectedAudioLanguage,
          matchFilters: prompt.matchFilters,
        );
      } else {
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
          customFormatSelector: prompt.customFormatSelector,
          audioMultiStreams: prompt.audioMultiStreams,
          selectedAudioLanguage: prompt.selectedAudioLanguage,
          playlistItems: prompt.playlistItems,
          matchFilters: prompt.matchFilters,
        );
      }
    } else {
      _enqueueSingleJob(
        prompt.mediaInfo,
        prompt.preset,
        prompt.outputDir,
        embedMetadata: prompt.embedMetadata,
        embedThumbnail: prompt.embedThumbnail,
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
    bool embedMetadata = true,
    bool embedThumbnail = true,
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
    final sanitizedTitle = outputNamer.sanitizeFileName(mediaInfo.title);
    final outPath = _buildOutputPath(
      outputDir,
      sanitizedTitle,
      preset,
      audioMultiStreams: audioMultiStreams,
    );

    final job = DownloadJob(
      id: DownloadJobId.create(),
      url: mediaInfo.url,
      title: mediaInfo.title,
      thumbnailUrl: mediaInfo.thumbnail,
      channel: mediaInfo.uploader,
      durationSeconds: mediaInfo.durationSeconds,
      preset: preset,
      outputPath: outPath,
      createdAt: DateTime.now(),
      embedMetadata: embedMetadata,
      embedThumbnail: embedThumbnail,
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
    final playlistFolderName = outputNamer.sanitizeFileName(
      playlistMedia.title,
    );
    final playlistDir = p.join(outputDir, playlistFolderName);

    for (int i = 0; i < entries.length; i++) {
      final entry = entries[i];
      final itemIndexStr = (i + 1).toString().padLeft(2, '0');
      final sanitizedTitle = outputNamer.sanitizeFileName(entry.title);
      final outPath = _buildOutputPath(
        playlistDir,
        '$itemIndexStr - $sanitizedTitle',
        preset,
        audioMultiStreams: audioMultiStreams,
        additionalReservedPaths: jobsToAdd.map((job) => job.outputPath),
      );

      jobsToAdd.add(
        DownloadJob(
          id: DownloadJobId.create(suffix: 'playlist-$i'),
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

    queueService.addPlaylistJobs(jobsToAdd);
    clearInspectedMedia();
  }

  void _enqueueConcatenatedPlaylistJob(
    MediaInfo playlistMedia,
    List<PlaylistEntry> selectedEntries,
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
    String? customFormatSelector,
    bool audioMultiStreams = false,
    String? selectedAudioLanguage,
    String? matchFilters,
  }) {
    final selectedIds = selectedEntries.map((entry) => entry.id).toSet();
    final allEntries = playlistMedia.playlistEntries ?? selectedEntries;
    final selectedIndexes = <String>[];
    for (var index = 0; index < allEntries.length; index++) {
      if (selectedIds.contains(allEntries[index].id)) {
        selectedIndexes.add('${index + 1}');
      }
    }
    if (selectedIndexes.isEmpty) {
      selectedIndexes.addAll(
        List.generate(selectedEntries.length, (index) => '${index + 1}'),
      );
    }

    final sanitizedTitle = outputNamer.sanitizeFileName(playlistMedia.title);
    final outputPath = _buildOutputPath(
      outputDir,
      '${sanitizedTitle}_unida',
      preset,
      audioMultiStreams: audioMultiStreams,
    );
    final duration = selectedEntries
        .map((entry) => entry.durationSeconds ?? 0)
        .fold<int>(0, (total, value) => total + value);

    queueService.addJob(
      DownloadJob(
        id: DownloadJobId.create(suffix: 'concat'),
        url: playlistMedia.url,
        title: playlistMedia.title,
        thumbnailUrl: playlistMedia.thumbnail,
        channel: playlistMedia.uploader,
        durationSeconds: duration > 0 ? duration : null,
        preset: preset,
        outputPath: outputPath,
        createdAt: DateTime.now(),
        playlistId: playlistMedia.id,
        embedSubtitles: embedSubtitles,
        burnSubtitles: burnSubtitles,
        subtitleLanguages: subtitleLanguages ?? 'es,en',
        sponsorblockRemove: sponsorblockRemove,
        concurrentFragments: concurrentFragments,
        browserCookies: browserCookies,
        rateLimit: rateLimit,
        downloadArchive: downloadArchive,
        concatPlaylist: true,
        customFormatSelector: customFormatSelector,
        audioMultiStreams: audioMultiStreams,
        selectedAudioLanguage: selectedAudioLanguage,
        playlistItems: selectedIndexes.join(','),
        matchFilters: matchFilters,
      ),
    );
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

  String _buildOutputPath(
    String directory,
    String baseName,
    Preset preset, {
    required bool audioMultiStreams,
    Iterable<String> additionalReservedPaths = const [],
  }) {
    return outputNamer.nextOutputPath(
      directory: directory,
      baseName: baseName,
      preset: preset,
      audioMultiStreams: audioMultiStreams,
      reservedPaths: [
        ...queueService.jobs.map((job) => job.outputPath),
        ...additionalReservedPaths,
      ],
    );
  }

  @override
  Future<void> close() async {
    await extractorProvider.cancelInspection();
    await _jobsSubscription?.cancel();
    await _persistenceErrorsSubscription?.cancel();
    return super.close();
  }
}
