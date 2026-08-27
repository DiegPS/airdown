// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'AirDown';

  @override
  String get navigation => 'NAVIGATION';

  @override
  String get downloads => 'Downloads';

  @override
  String get queue => 'Queue';

  @override
  String get tools => 'Tools';

  @override
  String get components => 'Components';

  @override
  String get enginesReady => 'Engines ready';

  @override
  String get acceleratedDownloadsActive => 'Accelerated downloads active';

  @override
  String get enginesLoading => 'Checking engines';

  @override
  String get enginesMissing => 'Setup required';

  @override
  String get gpuAvailable => 'GPU available for conversions';

  @override
  String get cpuProcessingAvailable => 'CPU processing available';

  @override
  String get installRequiredEngines => 'Install the required engines';

  @override
  String get activeDownloadsTitle => 'Active downloads';

  @override
  String get oneActiveDownloadMessage =>
      'There is 1 active download. You can pause it and continue next time.';

  @override
  String manyActiveDownloadsMessage(int count) {
    return 'There are $count active downloads. You can pause them and continue next time.';
  }

  @override
  String get activeOperationsTitle => 'Operations are still running';

  @override
  String get activeToolOperationMessage =>
      'A media tool is processing a file. It must be stopped before AirDown closes.';

  @override
  String activeCloseOperationsMessage(String operations) {
    return 'AirDown has operations in progress: $operations. Their state will be saved and they will be stopped safely before closing.';
  }

  @override
  String get closeOperationDownloads => 'downloads';

  @override
  String get closeOperationMediaTool => 'media tool';

  @override
  String get closeOperationInspection => 'link inspection';

  @override
  String get closeOperationComponents => 'component installation or update';

  @override
  String activeDownloadsAndToolMessage(int count) {
    return 'There are $count active downloads and a media tool is processing. Downloads can be paused; the tool will be stopped.';
  }

  @override
  String get cancel => 'Cancel';

  @override
  String get exitAnyway => 'Exit anyway';

  @override
  String get pauseAndExit => 'Pause and exit';

  @override
  String closeError(String error) {
    return 'AirDown could not close: $error';
  }

  @override
  String get settingsTitle => 'Settings and Advanced Tools';

  @override
  String get settingsDescription =>
      'Manage standalone download engines, browser integration, acceleration, and preferences.';

  @override
  String get appearanceAndLanguage => 'Appearance and language';

  @override
  String get appearanceAndLanguageDescription =>
      'Personalize AirDown and prepare the interface for more languages.';

  @override
  String get appLanguage => 'Application language';

  @override
  String get appearanceLanguageRowDescription =>
      'Choose the language used in menus, buttons, and messages.';

  @override
  String get spanish => 'Spanish';

  @override
  String get english => 'English';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeLight => 'Light';

  @override
  String get themeSystemDescription =>
      'Automatically follows the Windows light or dark theme.';

  @override
  String get themeDarkDescription =>
      'Always use AirDown\'s original dark theme.';

  @override
  String get themeLightDescription => 'Always use AirDown\'s new light theme.';

  @override
  String get capabilityPackages => 'AirDown Capability Packages';

  @override
  String get atomicInstallDescription =>
      'Atomic installation in %LOCALAPPDATA% with SHA-256 verification.';

  @override
  String get checkUpdates => 'Check for updates';

  @override
  String get hardwareAcceleration => 'Hardware Acceleration (GPU)';

  @override
  String get gpuAutomaticUsage =>
      'Automatically used for precise trimming and 9:16 conversion.';

  @override
  String activeEncoders(String encoders) {
    return 'Active encoders: $encoders • Automatically used for precise trimming and 9:16 conversion.';
  }

  @override
  String get gpuCpuFallback =>
      'No compatible hardware encoder was detected. Multi-core CPU will be used.';

  @override
  String get powerTools => 'Power Tools (yt-dlp)';

  @override
  String get browserSessionTitle => 'Import browser session and cookies';

  @override
  String get browserSessionDescription =>
      'Download private or age-restricted videos using your browser session.';

  @override
  String get sponsorBlockTitle => 'Automatically skip sponsors (SponsorBlock)';

  @override
  String get sponsorBlockDescription =>
      'Automatically removes advertisements, intros, and promotional segments.';

  @override
  String get embedSubtitlesTitle => 'Automatically embed subtitles';

  @override
  String get embedSubtitlesDescription =>
      'Downloads and embeds subtitle tracks into the video container.';

  @override
  String get rateLimitTitle => 'Download speed limit (-r)';

  @override
  String get rateLimitDescription =>
      'Limits bandwidth usage to avoid saturating your Internet connection.';

  @override
  String get noLimit => 'No limit (Maximum)';

  @override
  String get downloadArchiveDescription =>
      'Keeps a local record to automatically skip previously downloaded videos in recurring playlists.';

  @override
  String get avoidDuplicateDownloads =>
      'Avoid duplicate downloads (--download-archive)';

  @override
  String get generalDownloadPreferences => 'General download preferences';

  @override
  String get defaultDestinationFolder => 'Default destination folder';

  @override
  String get change => 'Change';

  @override
  String get maxConcurrentDownloads => 'Maximum simultaneous queue downloads';

  @override
  String get maxConcurrentDownloadsDescription =>
      'Number of concurrent downloads in the active queue.';

  @override
  String get ultraFastDownloads => 'Ultra-fast downloads';

  @override
  String get pasteAnyMediaLink =>
      'Paste any media link from YouTube, TikTok, Instagram, X, or more than 1,000 websites.';

  @override
  String downloadsInProgress(int count) {
    return '$count in progress';
  }

  @override
  String get quickRecipes => 'Quick recipes and presets';

  @override
  String get optimizedConfigurations => 'Optimized configurations';

  @override
  String get metadata => 'Metadata';

  @override
  String get artwork => 'Artwork';

  @override
  String get decoupledCapabilities => 'Decoupled capability architecture';

  @override
  String get decoupledCapabilitiesDescription =>
      'AirDown keeps its Windows installer lightweight. It transparently downloads and updates engines such as yt-dlp, FFmpeg, and Deno only when they are needed.';

  @override
  String get downloadQueue => 'Download queue';

  @override
  String queueStats(int active, int completed, int total) {
    return '$active active • $completed completed • $total total';
  }

  @override
  String get clearCompleted => 'Clear completed';

  @override
  String get filterAll => 'All';

  @override
  String get filterActive => 'In progress';

  @override
  String get filterCompleted => 'Completed';

  @override
  String get filterFailed => 'With errors';

  @override
  String get emptyQueue => 'There are no downloads in the queue';

  @override
  String get emptyFilter => 'There are no downloads in this filter';

  @override
  String get emptyQueueHint => 'Paste a link in the “Downloads” tab to begin.';

  @override
  String playlistAvailableVideos(String uploader, int count) {
    return '$uploader • $count available videos';
  }

  @override
  String get selectAll => 'Select all';

  @override
  String get deselectAll => 'Deselect all';

  @override
  String get concatPlaylistDescription =>
      'Join every video in the list into one final video file (--concat-playlist)';

  @override
  String selectedVideosCount(int selected, int total) {
    return '$selected of $total videos selected';
  }

  @override
  String joinAndDownloadVideos(int count) {
    return 'Join and download $count videos';
  }

  @override
  String downloadVideos(int count) {
    return 'Download $count videos';
  }

  @override
  String get downloadEngine => 'Download engine (yt-dlp)';

  @override
  String get downloadEngineDescription =>
      'Downloads videos, formats, and playlists from hundreds of websites.';

  @override
  String get mediaToolsEngine => 'Media tools (FFmpeg and FFprobe)';

  @override
  String get mediaToolsEngineDescription =>
      'Combines high-definition video and audio, converts formats, extracts audio, and inspects streams.';

  @override
  String get webCompatibilityEngine =>
      'Web compatibility engine (Deno ≥ 2.3.0)';

  @override
  String get webCompatibilityEngineDescription =>
      'Runs JavaScript to solve complex website challenges and signatures.';

  @override
  String get additionalCapabilitiesRequired =>
      'Additional capabilities required';

  @override
  String capabilitiesRequiredDescription(String components) {
    return 'This quality or format requires: $components. It is downloaded only once.';
  }

  @override
  String installingCapabilities(String progress) {
    return 'Installing capability packages... $progress%';
  }

  @override
  String get installAndContinue => 'Install and continue';

  @override
  String get setupAirDownTitle => 'Set up AirDown';

  @override
  String get setupAirDownDescription =>
      'AirDown will install the local engines it needs to download, combine, and process media. You will not need to configure anything manually.';

  @override
  String get installRecommendedEngines => 'Install recommended engines';

  @override
  String get installingRecommendedEngines => 'Preparing engines…';

  @override
  String get chooseComponents => 'Choose components';

  @override
  String get notNow => 'Not now';

  @override
  String get installing => 'Installing';

  @override
  String installingComponentProgress(String component, int progress) {
    return 'Installing $component… $progress%';
  }

  @override
  String get goToDownloads => 'Go to Downloads';

  @override
  String get openComponents => 'Open Components';

  @override
  String get emptyFilterHint => 'Choose another filter to see other downloads.';

  @override
  String get updateRequired => 'Update required';

  @override
  String get installed => 'Installed';

  @override
  String get notInstalled => 'Not installed';

  @override
  String versionLabel(String version) {
    return 'Version: $version';
  }

  @override
  String officialVersion(String version) {
    return 'Official: $version';
  }

  @override
  String channelLabel(String channel) {
    return 'Channel: $channel';
  }

  @override
  String releaseLabel(String release) {
    return 'Release: $release';
  }

  @override
  String sizeLabel(int size) {
    return 'Size: ~$size MB';
  }

  @override
  String downloadingComponent(String progress) {
    return 'Downloading and verifying component... $progress%';
  }

  @override
  String get restorePrevious => 'Restore previous';

  @override
  String get updateEngine => 'Update engine';

  @override
  String updateToVersion(String version) {
    return 'Update to $version';
  }

  @override
  String get reinstall => 'Reinstall';

  @override
  String get installComponent => 'Install component';

  @override
  String get statusQueued => 'Queued';

  @override
  String get statusFetchingMetadata => 'Fetching information';

  @override
  String get statusDownloading => 'Downloading';

  @override
  String get statusProcessing => 'Processing media';

  @override
  String get statusVerifying => 'Verifying file';

  @override
  String get statusCompleted => 'Completed';

  @override
  String get statusSkipped => 'Skipped: already downloaded';

  @override
  String get statusFailed => 'Error';

  @override
  String get statusPaused => 'Paused';

  @override
  String get statusCanceled => 'Canceled';

  @override
  String get pauseDownload => 'Pause download';

  @override
  String get resume => 'Resume';

  @override
  String get retry => 'Retry';

  @override
  String get delete => 'Delete';

  @override
  String get openInTools => 'Open in Tools (Remux, trim, audio, GIF...)';

  @override
  String get openFolder => 'Open folder';

  @override
  String get removeFromList => 'Remove from list';

  @override
  String errorLabel(String error) {
    return 'Error: $error';
  }

  @override
  String get webLink => 'Web link';

  @override
  String get pasteClipboard => 'Paste from clipboard';

  @override
  String get paste => 'Paste';

  @override
  String get urlHint => 'Paste a video or playlist link here...';

  @override
  String get singleVideoTooltip =>
      'Instantly download only this video without processing the entire playlist';

  @override
  String get onlyThisVideo => 'Only this video';

  @override
  String get playlistTooltip => 'Inspect every video in the playlist';

  @override
  String get playlist => 'Playlist';

  @override
  String get inspect => 'Inspect';

  @override
  String get mixedPlaylistDetected =>
      'A video inside a playlist was detected. You can process only this video immediately or inspect the complete playlist.';

  @override
  String playlistUrlDescription(int count) {
    return 'This URL is a playlist ($count items). You can download the current video or process the complete list.';
  }

  @override
  String get viewList => 'View list';

  @override
  String get combinedVideoAudio => 'Combined video and audio';

  @override
  String get audioOnly => 'Audio only';

  @override
  String get advancedOptions =>
      'Advanced options (multi-audio, filters, and subtitles)';

  @override
  String get allAudioTracks =>
      'Download every available audio track (master multi-audio MKV)';

  @override
  String get preferredAudioLanguage => 'Preferred audio language:';

  @override
  String get defaultMain => 'Default / Main';

  @override
  String get downloadEmbedSubtitles => 'Download and embed subtitles';

  @override
  String get spanishEnglish => 'Spanish + English';

  @override
  String get spanishOnly => 'Spanish only';

  @override
  String get englishOnly => 'English only';

  @override
  String get allLanguages => 'All languages';

  @override
  String get softSubtitles => 'Embedded (soft subtitles)';

  @override
  String get hardSubtitles => 'Burned into the video';

  @override
  String get skipSponsors => 'Skip sponsors and intros (SponsorBlock)';

  @override
  String get splitChapters =>
      'Automatically split by chapters (--split-chapters)';

  @override
  String get trimTimeRange => 'Trim a time range';

  @override
  String get to => 'to';

  @override
  String get videoRange => 'Video range (-I):';

  @override
  String get excludeLive => 'Exclude live streams';

  @override
  String get turboAcceleration => 'Turbo acceleration (download threads):';

  @override
  String get customTracks => 'Customize specific audio and video tracks (-f)';

  @override
  String get downloadThisVideo => 'Download this video';

  @override
  String get downloadNow => 'Download now';

  @override
  String get multimedia => 'Media';

  @override
  String get instantRemux => 'Instant remux';

  @override
  String get instantRemuxDescription =>
      'Changes the container without re-encoding or losing quality.';

  @override
  String get trimVideoAudio => 'Trim video / audio';

  @override
  String get trimVideoAudioDescription =>
      'Cuts by timestamps using fast or frame-perfect mode.';

  @override
  String get verticalConverter => '9:16 converter for Shorts / Reels';

  @override
  String get verticalConverterDescription =>
      'Adapts horizontal videos to vertical format with a blurred background or crop.';

  @override
  String get extractAudioTrack => 'Extract audio track';

  @override
  String get extractAudioDescription =>
      'Extracts audio to MP3 320 kbps, AAC, or direct stream copy.';

  @override
  String get normalizeAudio => 'Normalize audio (EBU R128)';

  @override
  String get normalizeAudioDescription =>
      'Balances loudness to the broadcast standard to avoid peaks and low volume.';

  @override
  String get silenceDetector => 'Silence detector and remover';

  @override
  String get silenceDetectorDescription =>
      'Analyzes and removes pauses from recordings and podcasts.';

  @override
  String get createOptimizedGif => 'Create optimized GIF';

  @override
  String get createGifDescription =>
      'Creates a smooth animation using an optimized color palette.';

  @override
  String get verifyFileIntegrity => 'Verify file integrity';

  @override
  String get verifyFileIntegrityDescription =>
      'Decodes the file to detect corruption or damaged frames.';

  @override
  String get contactSheet => 'Contact sheet (Storyboard)';

  @override
  String get contactSheetDescription =>
      'Creates a grid of frames that summarizes the content.';

  @override
  String get multimediaTool => 'Media tool';

  @override
  String get multimediaToolDescription =>
      'Processes and optimizes media files locally with FFmpeg.';

  @override
  String operationCompleted(String file) {
    return 'Operation completed successfully: $file';
  }

  @override
  String get processingWithFfmpeg => 'Processing file locally with FFmpeg...';

  @override
  String get dragMediaFile => 'Drag a media file here or paste its path';

  @override
  String get supportedMediaFormats =>
      'Supports MP4, MKV, WebM, MOV, AVI, MP3, M4A, FLAC, WAV, GIF, and more.';

  @override
  String get analyzeFile => 'Analyze file';

  @override
  String get remux => 'Remux';

  @override
  String get trim => 'Trim';

  @override
  String get extractAudio => 'Extract audio';

  @override
  String get normalize => 'Normalize';

  @override
  String get silences => 'Silences';

  @override
  String get createGif => 'Create GIF';

  @override
  String get verify => 'Verify';

  @override
  String get quickAccess => 'Quick access';

  @override
  String get clickToolHint => 'Click any tool to start or view details';

  @override
  String get categoryAll => 'All';

  @override
  String get categoryVideo => 'Video';

  @override
  String get categoryAudio => 'Audio';

  @override
  String get categoryMetadata => 'Metadata';

  @override
  String get availableTools => 'Available tools';

  @override
  String get duration => 'Duration';

  @override
  String get resolution => 'Resolution';

  @override
  String get videoCodec => 'Video codec';

  @override
  String get audioCodec => 'Audio codec';

  @override
  String get subtitles => 'Subtitles';

  @override
  String get targetFormat => 'Target format:';

  @override
  String get trimFile => 'Trim file';

  @override
  String get preciseMode => 'Precise mode (frame-perfect)';

  @override
  String get fastMode => 'Fast (-c copy, by keyframes)';

  @override
  String get adaptationStyle => 'Adaptation style:';

  @override
  String get verifyIntegrity => 'Verify integrity';

  @override
  String get integrityExplanation =>
      'FFmpeg will fully decode the file to check for damaged frames or bitstream corruption.';

  @override
  String get originalNotModified => 'The original file will not be modified.';

  @override
  String get gridLayout => 'Grid layout:';

  @override
  String get generateImage => 'Generate image';

  @override
  String get durationSeconds => 'Duration (sec):';

  @override
  String get generateGif => 'Generate GIF';

  @override
  String get normalizeExplanation =>
      'Applies the standard loudnorm filter to balance loudness without distortion.';

  @override
  String get videoStreamPreserved =>
      'The video stream will remain untouched (-c:v copy).';

  @override
  String get startNormalization => 'Start normalization';

  @override
  String get audioFormat => 'Audio format:';

  @override
  String get originalWithoutReencoding => 'Original stream without re-encoding';

  @override
  String get nonDestructiveAnalysis => 'Step 1: non-destructive analysis';

  @override
  String get silenceAnalysisDescription =>
      'Analyzes the file with silencedetect to calculate how much silence can be removed.';

  @override
  String get analysisCompleted => 'Analysis completed';

  @override
  String get removeSilences => 'Remove silences';

  @override
  String get container => 'Container';

  @override
  String get audioTracks => 'Audio tracks';

  @override
  String trackCount(int count) {
    return '$count tracks';
  }

  @override
  String get fileRecommendations => 'Recommendations for this file';

  @override
  String get recommendRemuxTitle => 'Convert to MP4 without re-encoding';

  @override
  String get recommendRemuxDescription =>
      'The detected codecs are MP4-compatible; change the container without re-encoding or quality loss.';

  @override
  String get recommendRemuxBadge => 'Compatible · Lossless';

  @override
  String get recommendRemuxAction => 'Remux to MP4';

  @override
  String get recommendMultipleAudioTitle => 'Multiple audio tracks detected';

  @override
  String recommendMultipleAudioDescription(int count) {
    return '$count tracks were detected. You can extract an independent audio track.';
  }

  @override
  String recommendMultipleAudioBadge(int count) {
    return '$count Audio Tracks';
  }

  @override
  String get recommendExtractAudioTitle => 'Extract audio track';

  @override
  String get recommendExtractAudioDescription =>
      'Save the audio as 320 kbps MP3 or high-fidelity AAC without processing video.';

  @override
  String get recommendExtractAudioBadge => 'Pure Audio';

  @override
  String get recommendExtractAudioAction => 'Extract Audio';

  @override
  String get recommendNormalizeTitle => 'Level audio volume';

  @override
  String get recommendNormalizeDescription =>
      'Adjusts audio loudness with loudnorm while preserving the original video.';

  @override
  String get recommendNormalizeAudioOnlyTitle => 'Normalize audio volume';

  @override
  String get recommendNormalizeAudioOnlyDescription =>
      'Normalizes to -14 LUFS for consistent playback on online platforms and limits peaks to -1.5 dBTP.';

  @override
  String get recommendNormalizeBadge => 'Loudnorm · -14 LUFS';

  @override
  String get recommendNormalizeAction => 'Normalize';

  @override
  String get recommendGifTitle => 'Create animated GIF / WebP';

  @override
  String get recommendGifDescription =>
      'Converts a segment into a high-fidelity GIF using an optimized palette.';

  @override
  String get recommendGifBadge => 'Palettegen';

  @override
  String get recommendGifAction => 'Create GIF';

  @override
  String get recommendVerticalTitle => 'Adapt to vertical format (9:16)';

  @override
  String get recommendVerticalDescription =>
      'Converts this horizontal video to 9:16 for TikTok, Reels, or Shorts with a blurred background.';

  @override
  String get recommendVerticalBadge => 'Shorts and TikTok';

  @override
  String get recommendVerticalAction => 'Convert to 9:16';

  @override
  String get recommendTrimTitle => 'Trim a specific segment';

  @override
  String get recommendTrimDescription =>
      'Cuts by timestamps in fast lossless or frame-perfect mode.';

  @override
  String get recommendTrimBadge => 'Trim';

  @override
  String get recommendTrimAction => 'Trim';

  @override
  String get preset4kBest => '4K maximum quality';

  @override
  String get preset1440pBest => '2K (1440p) maximum quality';

  @override
  String get preset1080p => '1080p Full HD (MP4)';

  @override
  String get preset720p => '720p HD (MP4)';

  @override
  String get preset480p => '480p lightweight (MP4)';

  @override
  String get presetMp3 => 'MP3 audio (320 kbps)';

  @override
  String get presetM4a => 'M4A audio (high-quality AAC)';

  @override
  String get presetOpus => 'Opus audio (voice / pure quality)';

  @override
  String get presetOriginalAudio => 'Original audio without conversion';

  @override
  String get recipeStandardVideo => 'Standard video (1080p MP4)';

  @override
  String get recipeMp3Artwork => 'MP3 music with artwork';

  @override
  String get recipeMaximumQuality => 'Maximum quality (4K)';

  @override
  String get selectMediaFile => 'Select a media file to use this tool';

  @override
  String get localFilePath => 'Local file path:';

  @override
  String get localFilePathExample => 'C:\\Videos\\file.mp4...';

  @override
  String get loadAndOpen => 'Load and open';

  @override
  String get localProcessingPrivacy =>
      'Process and optimize your files locally. Nothing is uploaded to the Internet.';

  @override
  String get changeFile => 'Change file';

  @override
  String get pastePath => 'Paste path from clipboard';

  @override
  String get browse => 'Browse';

  @override
  String get remuxDialogDescription =>
      'Changes the file container without re-encoding or losing quality.';

  @override
  String get startRemux => 'Start remux';

  @override
  String get trimIntervalDescription =>
      'Set the time interval containing the part you want to extract.';

  @override
  String get startTime => 'Start time:';

  @override
  String get endTime => 'End time:';

  @override
  String get highQualityH264 => 'Re-encodes using high-quality H.264';

  @override
  String get startTrim => 'Start trim';

  @override
  String get verticalDialogDescription =>
      'Reframes horizontal video as vertical 1080x1920 content for social networks.';

  @override
  String get blurBackground => 'Enlarged blurred background (Recommended)';

  @override
  String get centerCrop => 'Centered 9:16 crop';

  @override
  String get blackBars => 'Fit with black bars';

  @override
  String get convertVertical => 'Convert to 9:16';

  @override
  String get scanFile => 'Scan file';

  @override
  String frameGrid(int columns, int rows, int frames) {
    return '$columns × $rows ($frames frames)';
  }

  @override
  String get gifDialogDescription =>
      'Creates an animated GIF in two passes using an optimized color palette.';

  @override
  String get silenceDialogDescription =>
      'Detects pauses in voice recordings to condense the content and save time.';

  @override
  String get scanSilences => 'Scan silences';

  @override
  String detectedPauses(int count) {
    return 'Detected pauses: $count';
  }

  @override
  String removableTime(String time) {
    return 'Total removable time: $time';
  }

  @override
  String get disabled => 'Disabled';

  @override
  String get close => 'Close';

  @override
  String get minimize => 'Minimize';

  @override
  String get maximize => 'Maximize';

  @override
  String get restore => 'Restore';

  @override
  String get resultReady => 'File ready';

  @override
  String get openFile => 'Open file';

  @override
  String get operationRemux => 'Changing the container without quality loss...';

  @override
  String get operationGif => 'Creating an optimized GIF...';

  @override
  String get operationNormalizeAudio => 'Normalizing volume to -14 LUFS...';

  @override
  String get operationExtractAudio => 'Extracting the audio track...';

  @override
  String get operationFastTrim => 'Trimming quickly without re-encoding...';

  @override
  String get operationExactTrim => 'Trimming with frame-accurate precision...';

  @override
  String get operationVertical => 'Converting to vertical 9:16 format...';

  @override
  String get operationVerify => 'Verifying file integrity...';

  @override
  String get operationContactSheet => 'Creating the contact sheet...';

  @override
  String get operationDetectSilences => 'Analyzing silence intervals...';

  @override
  String get operationRemoveSilences => 'Removing silence from the file...';

  @override
  String get settingsSaveError =>
      'Settings could not be saved. Check the data folder permissions and try again.';

  @override
  String get historySaveError =>
      'Download history could not be saved. The current queue still works, but it may not be restored after restarting.';

  @override
  String get localPathHint =>
      'Paste a local file path (for example C:\\\\Videos\\\\stream.mkv)...';

  @override
  String producedFileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files produced',
      one: '1 file produced',
    );
    return '$_temp0';
  }

  @override
  String get errorOutdatedExtractor =>
      'The compatibility engine needs an update. AirDown will try automatically.';

  @override
  String get errorPrivateVideo =>
      'This video is private or requires special access.';

  @override
  String get errorUnavailableVideo => 'This content is no longer available.';

  @override
  String get errorGeoBlocked => 'This content is blocked in your region.';

  @override
  String get errorLoginRequired =>
      'This content requires sign-in or age verification.';

  @override
  String get errorNetwork => 'An internet connection problem occurred.';

  @override
  String get errorUnsupportedUrl => 'This link is unsupported or invalid.';

  @override
  String get errorUnknownDownload => 'The download could not be completed.';

  @override
  String get errorDownloadInterrupted =>
      'Communication with the download engine ended unexpectedly. You can retry the download.';

  @override
  String get errorOutputMissing =>
      'The engine finished without producing the expected file.';

  @override
  String get errorSubtitleBurnFailed =>
      'The subtitles could not be integrated into the video.';

  @override
  String get errorVerificationFailed =>
      'The produced file did not pass integrity verification.';

  @override
  String get errorExtractorRepairFailed =>
      'The download engine could not be updated.';

  @override
  String get repairingExtractor =>
      'Updating the engine and retrying automatically...';

  @override
  String get invalidTimestamp => 'Use a valid time, such as 00:30 or 01:02:15.';

  @override
  String get endMustFollowStart =>
      'The end time must be later than the start time.';

  @override
  String get invalidPositiveDuration =>
      'Duration must be a number greater than zero.';

  @override
  String get invalidPlaylistRange => 'Use a valid range, such as 1:20.';

  @override
  String get filePathRequired => 'Select or paste a file path.';

  @override
  String get fileDoesNotExist => 'The selected file no longer exists.';

  @override
  String get cancelAnalysis => 'Cancel analysis';

  @override
  String get analysisCancelled => 'Analysis cancelled.';

  @override
  String get toolErrorAnalyze => 'The file could not be analyzed.';

  @override
  String get toolErrorProcess => 'The media operation could not be completed.';

  @override
  String get componentInstallError => 'The component could not be installed.';

  @override
  String get componentUpdateError => 'Some updates could not be checked.';

  @override
  String get componentRollbackError =>
      'The previous version could not be restored.';

  @override
  String get inspectionFailed => 'The link could not be inspected.';

  @override
  String get inspectionEngineInstallFailed =>
      'The engine required to inspect the link could not be installed.';

  @override
  String get openFileFailed =>
      'The file could not be opened. It may have been moved or deleted.';

  @override
  String get openFolderFailed => 'The destination folder could not be opened.';

  @override
  String get recipesRequireInspection =>
      'Inspect a link before using this recipe.';

  @override
  String get errorDetailsAvailableInLog =>
      'Technical details were saved to the diagnostics log.';
}
