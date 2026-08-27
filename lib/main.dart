import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:window_manager/window_manager.dart';

import 'core/components/component_downloader.dart';
import 'core/components/hardware_capability_detector.dart';
import 'core/components/component_manager.dart';
import 'core/components/component_models.dart';
import 'core/components/process_runner.dart';
import 'core/downloader/download_history_storage.dart';
import 'core/downloader/download_queue_service.dart';
import 'core/downloader/extractor_provider.dart';
import 'core/downloader/ffprobe_verifier.dart';
import 'core/downloader/yt_dlp_provider.dart';
import 'core/diagnostics/app_diagnostics.dart';
import 'core/tools/media_tools_service.dart';
import 'l10n/generated/app_localizations.dart';
import 'core/settings/settings_storage.dart';
import 'state/component_cubit.dart';
import 'state/download_cubit.dart';
import 'state/settings_cubit.dart';
import 'state/tools_cubit.dart';
import 'ui/app.dart';
import 'ui/theme.dart';

Future<String> _resolveAppDataPath() async {
  try {
    if (Platform.isWindows) {
      final localAppData = Platform.environment['LOCALAPPDATA'];
      if (localAppData != null && localAppData.isNotEmpty) {
        return p.join(localAppData, 'AirDown');
      }
    }
    final appSupport = await getApplicationSupportDirectory();
    return appSupport.path;
  } catch (error, stackTrace) {
    AppDiagnostics.record(
      'startup.app_data_path_fallback',
      error: error,
      stackTrace: stackTrace,
    );
    return p.join(Directory.current.path, '.airdown');
  }
}

Future<String> _resolveDownloadsPath() async {
  try {
    final downloads = await getDownloadsDirectory();
    if (downloads != null) {
      return downloads.path;
    }
    if (Platform.isWindows) {
      final userProfile = Platform.environment['USERPROFILE'];
      if (userProfile != null) {
        return p.join(userProfile, 'Downloads');
      }
    }
    return Directory.current.path;
  } catch (error, stackTrace) {
    AppDiagnostics.record(
      'startup.downloads_path_fallback',
      error: error,
      stackTrace: stackTrace,
    );
    return Directory.current.path;
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    AppDiagnostics.record(
      'flutter.unhandled_error',
      level: AppDiagnosticLevel.error,
      error: details.exception,
      stackTrace: details.stack,
    );
  };
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    AppDiagnostics.record(
      'platform.unhandled_error',
      level: AppDiagnosticLevel.error,
      error: error,
      stackTrace: stackTrace,
    );
    return false;
  };

  if (!Platform.environment.containsKey('FLUTTER_TEST') &&
      (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    try {
      await windowManager.ensureInitialized();
      const windowOptions = WindowOptions(
        size: Size(1240, 800),
        minimumSize: Size(980, 640),
        center: true,
        backgroundColor: Colors.transparent,
        skipTaskbar: false,
        titleBarStyle: TitleBarStyle.hidden,
      );
      windowManager.waitUntilReadyToShow(windowOptions, () async {
        await windowManager.show();
        await windowManager.focus();
      });
    } catch (error, stackTrace) {
      AppDiagnostics.record(
        'startup.window_initialization_failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  final appDataPath = await _resolveAppDataPath();
  await AppDiagnostics.initialize(appDataPath);
  final componentsPath = p.join(appDataPath, 'components');
  final downloadsPath = await _resolveDownloadsPath();

  final processRunner = TrackingProcessRunner();
  final hardwareCapabilityDetector = HardwareCapabilityDetector(
    processRunner: processRunner,
  );
  final componentManager = ComponentManager(
    basePath: componentsPath,
    processRunner: processRunner,
  );

  final ytDlpPath = componentManager.getExecutablePath(ComponentType.ytDlp);
  final ffprobePath = componentManager.getExecutablePath(
    ComponentType.ffmpeg,
    binaryName: 'ffprobe.exe',
  );
  final ffmpegDir = componentManager.getComponentDirectory(
    ComponentType.ffmpeg,
  );
  final denoPath = componentManager.getExecutablePath(ComponentType.deno);

  final extractorProvider = YtDlpProvider(
    ytDlpExecutablePath: ytDlpPath,
    processRunner: processRunner,
    denoLocation: denoPath,
  );

  final ffprobeVerifier = FfprobeVerifier(
    ffprobeExecutablePath: ffprobePath,
    processRunner: processRunner,
  );

  final historyStorage = DownloadHistoryStorage(
    storageDirectoryPath: appDataPath,
  );
  final settingsStorage = SettingsStorage(storageDirectoryPath: appDataPath);
  final storedSettingsJson = await settingsStorage.load();
  final initialSettings = storedSettingsJson == null
      ? SettingsState(downloadDirectory: downloadsPath)
      : SettingsState.fromJson(
          storedSettingsJson,
          fallbackDownloadDirectory: downloadsPath,
        );

  final queueService = DownloadQueueService(
    extractorProvider: extractorProvider,
    ffprobeVerifier: ffprobeVerifier,
    historyStorage: historyStorage,
    ffmpegLocation: ffmpegDir,
    maxConcurrentDownloads: initialSettings.maxConcurrentDownloads,
    processRunner: processRunner,
  );

  await queueService.initialize();

  // Self-Healing: when yt-dlp extractor fails with nsig/signature error, auto-update yt-dlp
  queueService.onOutdatedExtractorDetected = () async {
    final downloader = ComponentDownloader(componentManager: componentManager);
    try {
      await downloader.downloadAndInstall(type: ComponentType.ytDlp);
    } finally {
      downloader.close();
    }
  };

  runApp(
    AirDownApp(
      componentManager: componentManager,
      extractorProvider: extractorProvider,
      queueService: queueService,
      initialDownloadDir: downloadsPath,
      settingsStorage: settingsStorage,
      initialSettings: initialSettings,
      hardwareCapabilityDetector: hardwareCapabilityDetector,
    ),
  );
}

class AirDownApp extends StatelessWidget {
  final ComponentManager componentManager;
  final ExtractorProvider extractorProvider;
  final DownloadQueueService queueService;
  final String initialDownloadDir;
  final SettingsStorage? settingsStorage;
  final SettingsState? initialSettings;
  final HardwareCapabilityDetector hardwareCapabilityDetector;

  const AirDownApp({
    super.key,
    required this.componentManager,
    required this.extractorProvider,
    required this.queueService,
    required this.initialDownloadDir,
    this.settingsStorage,
    this.initialSettings,
    this.hardwareCapabilityDetector = const HardwareCapabilityDetector(),
  });

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<SettingsCubit>(
          create: (_) {
            final cubit = SettingsCubit(
              initialDownloadDir: initialDownloadDir,
              initialState: initialSettings,
              queueService: queueService,
              storage: settingsStorage,
            );
            if (initialSettings == null) cubit.load();
            return cubit;
          },
        ),
        BlocProvider<ComponentCubit>(
          create: (_) =>
              ComponentCubit(
                componentManager: componentManager,
                hardwareCapabilityDetector: hardwareCapabilityDetector,
              )..initialize(
                checkUpdates: !Platform.environment.containsKey('FLUTTER_TEST'),
              ),
        ),
        BlocProvider<DownloadCubit>(
          create: (_) => DownloadCubit(
            extractorProvider: extractorProvider,
            componentManager: componentManager,
            queueService: queueService,
          ),
        ),
        BlocProvider<ToolsCubit>(
          create: (providerContext) => ToolsCubit(
            componentManager: componentManager,
            mediaToolsService: MediaToolsService(
              ffmpegExecutablePath: componentManager.getExecutablePath(
                ComponentType.ffmpeg,
              ),
              ffprobeExecutablePath: componentManager.getExecutablePath(
                ComponentType.ffmpeg,
                binaryName: 'ffprobe.exe',
              ),
              processRunner: componentManager.processRunner,
              hardwareCapabilitiesProvider: () async {
                final cached = providerContext
                    .read<ComponentCubit>()
                    .state
                    .hardwareCapabilities;
                return cached ??
                    hardwareCapabilityDetector.detectCapabilities(
                      componentManager.getExecutablePath(ComponentType.ffmpeg),
                    );
              },
            ),
          ),
        ),
      ],
      child: BlocBuilder<SettingsCubit, SettingsState>(
        builder: (context, settings) => MaterialApp(
          onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
          debugShowCheckedModeBanner: false,
          locale: Locale(settings.language.name),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AirDownTheme.lightTheme,
          darkTheme: AirDownTheme.darkTheme,
          themeMode: switch (settings.themePreference) {
            AppThemePreference.system => ThemeMode.system,
            AppThemePreference.dark => ThemeMode.dark,
            AppThemePreference.light => ThemeMode.light,
          },
          home: const AirDownAppRoot(),
        ),
      ),
    );
  }
}
