import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/downloader/download_queue_service.dart';
import '../core/settings/settings_storage.dart';

enum AppThemePreference { system, dark, light }

enum AppLanguage { es, en }

class SettingsState extends Equatable {
  final String downloadDirectory;
  final int maxConcurrentDownloads;
  final AppThemePreference themePreference;
  final AppLanguage language;
  final String? persistenceError;

  // Power User / yt-dlp Advanced Settings
  final int turboFragments; // 1, 2, 4, 8, 16
  final String
  browserCookies; // 'none', 'edge', 'chrome', 'firefox', 'brave', 'opera'
  final bool autoSponsorBlock;
  final bool autoEmbedSubtitles;
  final String defaultSubtitleLanguage;
  final String rateLimit; // 'none', '5M', '10M', '25M'
  final bool enableDownloadArchive;

  const SettingsState({
    required this.downloadDirectory,
    this.maxConcurrentDownloads = 3,
    this.themePreference = AppThemePreference.system,
    this.language = AppLanguage.es,
    this.persistenceError,
    this.turboFragments = 4,
    this.browserCookies = 'none',
    this.autoSponsorBlock = false,
    this.autoEmbedSubtitles = false,
    this.defaultSubtitleLanguage = 'es,en',
    this.rateLimit = 'none',
    this.enableDownloadArchive = true,
  });

  factory SettingsState.fromJson(Map<String, dynamic> json) {
    return SettingsState(
      downloadDirectory:
          json['downloadDirectory'] as String? ?? 'C:\\Downloads',
      maxConcurrentDownloads:
          (json['maxConcurrentDownloads'] as num?)?.toInt().clamp(1, 6) ?? 3,
      themePreference: AppThemePreference.values.firstWhere(
        (value) => value.name == json['themePreference'],
        orElse: () => AppThemePreference.system,
      ),
      language: AppLanguage.values.firstWhere(
        (value) => value.name == json['language'],
        orElse: () => AppLanguage.es,
      ),
      turboFragments: (json['turboFragments'] as num?)?.toInt() ?? 4,
      browserCookies: json['browserCookies'] as String? ?? 'none',
      autoSponsorBlock: json['autoSponsorBlock'] as bool? ?? false,
      autoEmbedSubtitles: json['autoEmbedSubtitles'] as bool? ?? false,
      defaultSubtitleLanguage:
          json['defaultSubtitleLanguage'] as String? ?? 'es,en',
      rateLimit: json['rateLimit'] as String? ?? 'none',
      enableDownloadArchive: json['enableDownloadArchive'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
    'downloadDirectory': downloadDirectory,
    'maxConcurrentDownloads': maxConcurrentDownloads,
    'themePreference': themePreference.name,
    'language': language.name,
    'turboFragments': turboFragments,
    'browserCookies': browserCookies,
    'autoSponsorBlock': autoSponsorBlock,
    'autoEmbedSubtitles': autoEmbedSubtitles,
    'defaultSubtitleLanguage': defaultSubtitleLanguage,
    'rateLimit': rateLimit,
    'enableDownloadArchive': enableDownloadArchive,
  };

  SettingsState copyWith({
    String? downloadDirectory,
    int? maxConcurrentDownloads,
    AppThemePreference? themePreference,
    AppLanguage? language,
    int? turboFragments,
    String? browserCookies,
    bool? autoSponsorBlock,
    bool? autoEmbedSubtitles,
    String? defaultSubtitleLanguage,
    String? rateLimit,
    bool? enableDownloadArchive,
    String? persistenceError,
    bool clearPersistenceError = false,
  }) {
    return SettingsState(
      downloadDirectory: downloadDirectory ?? this.downloadDirectory,
      maxConcurrentDownloads:
          maxConcurrentDownloads ?? this.maxConcurrentDownloads,
      themePreference: themePreference ?? this.themePreference,
      language: language ?? this.language,
      persistenceError: clearPersistenceError
          ? null
          : (persistenceError ?? this.persistenceError),
      turboFragments: turboFragments ?? this.turboFragments,
      browserCookies: browserCookies ?? this.browserCookies,
      autoSponsorBlock: autoSponsorBlock ?? this.autoSponsorBlock,
      autoEmbedSubtitles: autoEmbedSubtitles ?? this.autoEmbedSubtitles,
      defaultSubtitleLanguage:
          defaultSubtitleLanguage ?? this.defaultSubtitleLanguage,
      rateLimit: rateLimit ?? this.rateLimit,
      enableDownloadArchive:
          enableDownloadArchive ?? this.enableDownloadArchive,
    );
  }

  @override
  List<Object?> get props => [
    downloadDirectory,
    maxConcurrentDownloads,
    themePreference,
    language,
    persistenceError,
    turboFragments,
    browserCookies,
    autoSponsorBlock,
    autoEmbedSubtitles,
    defaultSubtitleLanguage,
    rateLimit,
    enableDownloadArchive,
  ];
}

class SettingsCubit extends Cubit<SettingsState> {
  final DownloadQueueService? queueService;
  final SettingsStorage? storage;
  Object? lastPersistenceError;

  SettingsCubit({
    String initialDownloadDir = 'C:\\Downloads',
    SettingsState? initialState,
    this.queueService,
    this.storage,
  }) : super(
         initialState ?? SettingsState(downloadDirectory: initialDownloadDir),
       );

  Future<void> load() async {
    final storedJson = await storage?.load();
    if (storedJson == null) return;
    final stored = SettingsState.fromJson(storedJson);
    emit(stored);
    queueService?.setMaxConcurrentDownloads(stored.maxConcurrentDownloads);
  }

  void _update(SettingsState next) {
    emit(next.copyWith(clearPersistenceError: true));
    storage
        ?.save(next.toJson())
        .then((_) {
          lastPersistenceError = null;
          if (!isClosed && state.persistenceError != null) {
            emit(state.copyWith(clearPersistenceError: true));
          }
        })
        .catchError((Object error) {
          lastPersistenceError = error;
          if (!isClosed) {
            emit(state.copyWith(persistenceError: error.toString()));
          }
        });
  }

  void setDownloadDirectory(String path) {
    if (path.trim().isEmpty) return;
    _update(state.copyWith(downloadDirectory: path));
  }

  void setMaxConcurrentDownloads(int count) {
    if (count < 1 || count > 10) return;
    _update(state.copyWith(maxConcurrentDownloads: count));
    queueService?.setMaxConcurrentDownloads(count);
  }

  void setThemePreference(AppThemePreference preference) {
    _update(state.copyWith(themePreference: preference));
  }

  void setLanguage(AppLanguage language) {
    _update(state.copyWith(language: language));
  }

  void setTurboFragments(int threads) {
    _update(state.copyWith(turboFragments: threads));
  }

  void setBrowserCookies(String browser) {
    _update(state.copyWith(browserCookies: browser));
  }

  void setAutoSponsorBlock(bool enabled) {
    _update(state.copyWith(autoSponsorBlock: enabled));
  }

  void setAutoEmbedSubtitles(bool enabled) {
    _update(state.copyWith(autoEmbedSubtitles: enabled));
  }

  void setDefaultSubtitleLanguage(String lang) {
    _update(state.copyWith(defaultSubtitleLanguage: lang));
  }

  void setRateLimit(String limit) {
    _update(state.copyWith(rateLimit: limit));
  }

  void setEnableDownloadArchive(bool enabled) {
    _update(state.copyWith(enableDownloadArchive: enabled));
  }

  @override
  Future<void> close() async {
    await storage?.flush();
    return super.close();
  }
}
