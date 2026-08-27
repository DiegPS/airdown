import '../core/downloader/preset_engine.dart';
import 'generated/app_localizations.dart';

extension AirDownLocalizations on AppLocalizations {
  String presetLabel(Preset preset) {
    return switch (preset.id) {
      'video_4k_best' => preset4kBest,
      'video_1440p_best' => preset1440pBest,
      'video_1080p_mp4' => preset1080p,
      'video_720p_mp4' => preset720p,
      'video_480p_mp4' => preset480p,
      'audio_mp3' => presetMp3,
      'audio_m4a' => presetM4a,
      'audio_opus' => presetOpus,
      'audio_original' => presetOriginalAudio,
      _ => preset.label,
    };
  }

  String recipeName(DownloadRecipe recipe) {
    return switch (recipe.id) {
      'rec_default_video' => recipeStandardVideo,
      'rec_music' => recipeMp3Artwork,
      'rec_max_quality' => recipeMaximumQuality,
      _ => recipe.name,
    };
  }

  String downloadFailure(String? code, String fallback) {
    return switch (code) {
      'outdatedExtractor' => errorOutdatedExtractor,
      'privateVideo' => errorPrivateVideo,
      'unavailableVideo' => errorUnavailableVideo,
      'geoBlocked' => errorGeoBlocked,
      'loginRequired' => errorLoginRequired,
      'network' => errorNetwork,
      'unsupportedUrl' => errorUnsupportedUrl,
      'unknown' => errorUnknownDownload,
      'outputMissing' => errorOutputMissing,
      'subtitleBurnFailed' => errorSubtitleBurnFailed,
      'verificationFailed' => errorVerificationFailed,
      'extractorRepairFailed' => errorExtractorRepairFailed,
      'repairingExtractor' => repairingExtractor,
      'downloadInterrupted' => errorDownloadInterrupted,
      _ => fallback.length <= 240 ? fallback : errorUnknownDownload,
    };
  }

  String toolFailure(String? code) {
    return switch (code) {
      'cancelled' || 'analysisCancelled' => analysisCancelled,
      'analysisFailed' => toolErrorAnalyze,
      _ => toolErrorProcess,
    };
  }

  String componentFailure(String? code) {
    return switch (code) {
      'updateFailed' => componentUpdateError,
      'rollbackFailed' => componentRollbackError,
      _ => componentInstallError,
    };
  }

  String inspectionFailure(String? code) {
    return switch (code) {
      'engineInstallFailed' => inspectionEngineInstallFailed,
      _ => inspectionFailed,
    };
  }
}
