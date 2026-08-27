import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path/path.dart' as p;

import '../core/components/component_downloader.dart';
import '../core/components/component_manager.dart';
import '../core/components/component_models.dart';
import '../core/components/hardware_capability_detector.dart';
import '../core/diagnostics/app_diagnostics.dart';

class ComponentState extends Equatable {
  final Map<ComponentType, ComponentInfo> components;
  final HardwareCapabilities? hardwareCapabilities;
  final bool isLoading;
  final double downloadProgress; // 0.0 to 1.0
  final ComponentType? downloadingType;
  final String? error;
  final String? errorCode;
  final bool isCheckingUpdates;
  final bool isDetectingHardware;

  const ComponentState({
    required this.components,
    this.hardwareCapabilities,
    this.isLoading = false,
    this.downloadProgress = 0.0,
    this.downloadingType,
    this.error,
    this.errorCode,
    this.isCheckingUpdates = false,
    this.isDetectingHardware = false,
  });

  bool get hasActiveOperation =>
      isLoading ||
      isCheckingUpdates ||
      isDetectingHardware ||
      downloadingType != null;

  factory ComponentState.initial() {
    return const ComponentState(
      components: {
        ComponentType.ytDlp: ComponentInfo(
          type: ComponentType.ytDlp,
          displayName: 'Motor de descargas (yt-dlp)',
          description: 'Descarga videos, formatos y listas de reproducción desde cientos de sitios web.',
          sizeEstimateMb: 18,
        ),
        ComponentType.ffmpeg: ComponentInfo(
          type: ComponentType.ffmpeg,
          displayName: 'Herramientas multimedia (FFmpeg & FFprobe)',
          description: 'Combina video y audio en alta definición (1080p, 4K), convierte formatos, extrae MP3 e inspecciona streams con FFprobe.',
          sizeEstimateMb: 85,
        ),
        ComponentType.deno: ComponentInfo(
          type: ComponentType.deno,
          displayName: 'Motor de compatibilidad web (Deno ≥ 2.3.0)',
          description: 'Ejecuta scripts JavaScript (EJS) para resolver desafíos y firmas nsig complejas de YouTube.',
          sizeEstimateMb: 35,
        ),
      },
    );
  }

  ComponentState copyWith({
    Map<ComponentType, ComponentInfo>? components,
    HardwareCapabilities? hardwareCapabilities,
    bool? isLoading,
    double? downloadProgress,
    ComponentType? downloadingType,
    String? error,
    String? errorCode,
    bool? isCheckingUpdates,
    bool? isDetectingHardware,
    bool clearError = false,
    bool clearDownloadingType = false,
    bool clearHardwareCapabilities = false,
  }) {
    return ComponentState(
      components: components ?? this.components,
      hardwareCapabilities: clearHardwareCapabilities
          ? null
          : (hardwareCapabilities ?? this.hardwareCapabilities),
      isLoading: isLoading ?? this.isLoading,
      downloadProgress: downloadProgress ?? this.downloadProgress,
      downloadingType: clearDownloadingType
          ? null
          : (downloadingType ?? this.downloadingType),
      error: clearError ? null : (error ?? this.error),
      errorCode: clearError ? null : (errorCode ?? this.errorCode),
      isCheckingUpdates: isCheckingUpdates ?? this.isCheckingUpdates,
      isDetectingHardware: isDetectingHardware ?? this.isDetectingHardware,
    );
  }

  @override
  List<Object?> get props => [
    components,
    hardwareCapabilities,
    isLoading,
    downloadProgress,
    downloadingType,
    error,
    errorCode,
    isCheckingUpdates,
    isDetectingHardware,
  ];
}

class ComponentCubit extends Cubit<ComponentState> {
  final ComponentManager componentManager;
  final ComponentDownloader? componentDownloader;
  final HardwareCapabilityDetector hardwareCapabilityDetector;
  Future<void>? _hardwareDetectionFuture;

  File? _dataFile(String name) {
    try {
      return File(p.join(componentManager.basePath, name));
    } catch (error, stackTrace) {
      AppDiagnostics.record(
        'components.data_path_unavailable',
        error: error,
        stackTrace: stackTrace,
        data: {'file': name},
      );
      return null;
    }
  }

  ComponentCubit({
    required this.componentManager,
    ComponentDownloader? componentDownloader,
    HardwareCapabilityDetector? hardwareCapabilityDetector,
  }) : componentDownloader =
           componentDownloader ??
           ComponentDownloader(componentManager: componentManager),
       hardwareCapabilityDetector =
           hardwareCapabilityDetector ?? const HardwareCapabilityDetector(),
       super(ComponentState.initial());

  Future<void> initialize({bool checkUpdates = true}) async {
    await loadComponents();
    if (checkUpdates && !isClosed && await _automaticUpdateCheckIsDue()) {
      await checkForUpdates(silent: true, recordCheck: true);
    }
  }

  Future<void> loadComponents({
    Set<ComponentType> clearUpdateStateFor = const {},
  }) async {
    emit(state.copyWith(isLoading: true, clearError: true));

    try {
      await componentManager.recoverInterruptedInstallations();
    } catch (error, stackTrace) {
      AppDiagnostics.record(
        'components.recovery_scan_failed',
        error: error,
        stackTrace: stackTrace,
      );
      // Loading must remain available even if recovery cannot inspect a slot.
    }

    final updated = Map<ComponentType, ComponentInfo>.from(state.components);
    HardwareCapabilities? caps;
    String? ffmpegIdentity;
    String? ffmpegPath;

    for (final type in ComponentType.values) {
      final isInstalled = await componentManager.isComponentInstalled(type);
      final version = await componentManager.getInstalledVersion(type);
      final path = isInstalled
          ? componentManager.getExecutablePath(type)
          : null;

      final current = updated[type]!;
      ComponentInstallationMetadata? metadata;
      var rollbackAvailable = false;
      try {
        metadata = await componentManager.getInstallationMetadata(type);
        rollbackAvailable = await componentManager.hasPreviousVersion(type);
      } catch (error, stackTrace) {
        AppDiagnostics.record(
          'components.metadata_read_failed',
          error: error,
          stackTrace: stackTrace,
          data: {'component': type.name},
        );
      }
      final clearUpdate = clearUpdateStateFor.contains(type);
      final installedIdentity = metadata?.sourceReleaseTag ?? version;
      final refreshedUpdateAvailable =
          !clearUpdate &&
              isInstalled &&
              current.latestVersion != null &&
              installedIdentity != null
          ? _isNewerOfficialRelease(
              type,
              current.latestVersion!,
              installedIdentity,
            )
          : (clearUpdate ? false : current.updateAvailable);
      updated[type] = current.copyWith(
        status: isInstalled
            ? ComponentStatus.installed
            : ComponentStatus.notInstalled,
        version: version,
        path: path,
        sourceReleaseTag: metadata?.sourceReleaseTag,
        releaseChannel: metadata?.releaseChannel,
        rollbackAvailable: rollbackAvailable,
        updateAvailable: refreshedUpdateAvailable,
        clearLatestVersion: clearUpdate,
        clearVersion: !isInstalled,
        clearPath: !isInstalled,
        clearSourceReleaseTag:
            !isInstalled || metadata?.sourceReleaseTag == null,
        clearReleaseChannel: !isInstalled || metadata?.releaseChannel == null,
      );

      if (type == ComponentType.ffmpeg && isInstalled && path != null) {
        ffmpegIdentity = metadata?.sourceReleaseTag ?? version;
        ffmpegPath = path;
      }
    }

    if (ffmpegIdentity != null) {
      caps = await _loadCachedHardwareCapabilities(ffmpegIdentity);
    }

    emit(
      state.copyWith(
        components: updated,
        hardwareCapabilities: caps,
        clearHardwareCapabilities: caps == null,
        isLoading: false,
        isDetectingHardware: false,
      ),
    );
    if (ffmpegPath != null && ffmpegIdentity != null && caps == null) {
      unawaited(_detectAndCacheHardware(ffmpegPath, ffmpegIdentity));
    }
  }

  Future<HardwareCapabilities?> _loadCachedHardwareCapabilities(
    String ffmpegIdentity,
  ) async {
    final cacheFile = _dataFile('hardware_capabilities.json');
    if (cacheFile == null || !await cacheFile.exists()) return null;
    try {
      final decoded = jsonDecode(await cacheFile.readAsString());
      if (decoded is! Map<String, dynamic> ||
          decoded['ffmpegIdentity'] != ffmpegIdentity ||
          decoded['capabilities'] is! Map<String, dynamic>) {
        return null;
      }
      return HardwareCapabilities.fromJson(
        decoded['capabilities'] as Map<String, dynamic>,
      );
    } catch (error, stackTrace) {
      AppDiagnostics.record(
        'hardware.cache_read_failed',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  Future<void> _detectAndCacheHardware(
    String ffmpegPath,
    String ffmpegIdentity,
  ) {
    return _hardwareDetectionFuture ??= () async {
      if (!isClosed) emit(state.copyWith(isDetectingHardware: true));
      try {
        final capabilities = await hardwareCapabilityDetector
            .detectCapabilities(ffmpegPath);
        final cacheFile = _dataFile('hardware_capabilities.json');
        if (cacheFile != null) {
          await cacheFile.parent.create(recursive: true);
          await cacheFile.writeAsString(
            jsonEncode({
              'ffmpegIdentity': ffmpegIdentity,
              'capabilities': capabilities.toJson(),
            }),
            flush: true,
          );
        }
        if (!isClosed) {
          emit(
            state.copyWith(
              hardwareCapabilities: capabilities,
              isDetectingHardware: false,
            ),
          );
        }
      } catch (error, stackTrace) {
        AppDiagnostics.record(
          'hardware.detection_failed',
          error: error,
          stackTrace: stackTrace,
          data: {'ffmpegIdentity': ffmpegIdentity},
        );
        if (!isClosed) emit(state.copyWith(isDetectingHardware: false));
      } finally {
        _hardwareDetectionFuture = null;
      }
    }();
  }

  Future<bool> _automaticUpdateCheckIsDue() async {
    final updateCheckFile = _dataFile('last_update_check.txt');
    if (updateCheckFile == null || !await updateCheckFile.exists()) return true;
    try {
      final lastCheck = DateTime.parse(await updateCheckFile.readAsString());
      return DateTime.now().difference(lastCheck) >= const Duration(hours: 24);
    } catch (error, stackTrace) {
      AppDiagnostics.record(
        'components.update_timestamp_read_failed',
        error: error,
        stackTrace: stackTrace,
      );
      return true;
    }
  }

  Future<bool> installComponent(
    ComponentType type, {
    List<int>? preloadedBytes,
  }) async {
    emit(
      state.copyWith(
        downloadingType: type,
        downloadProgress: 0.0,
        clearError: true,
      ),
    );

    try {
      if (componentDownloader != null) {
        await componentDownloader!.downloadAndInstall(
          type: type,
          preloadedBytes: preloadedBytes,
          onProgress: (progress, downloaded, total) {
            emit(state.copyWith(downloadProgress: progress));
          },
        );
      }
      await loadComponents(clearUpdateStateFor: {type});
      return await componentManager.isComponentInstalled(type);
    } catch (e, stackTrace) {
      AppDiagnostics.record(
        'components.install_failed',
        level: AppDiagnosticLevel.error,
        error: e,
        stackTrace: stackTrace,
        data: {'component': type.name},
      );
      emit(
        state.copyWith(errorCode: 'installFailed', clearDownloadingType: true),
      );
      return false;
    } finally {
      emit(state.copyWith(clearDownloadingType: true, downloadProgress: 0.0));
    }
  }

  Future<void> checkForUpdates({
    bool silent = false,
    bool recordCheck = true,
  }) async {
    emit(state.copyWith(isCheckingUpdates: true, clearError: true));
    final updated = Map<ComponentType, ComponentInfo>.from(state.components);
    final failures = <String>[];
    await Future.wait(
      ComponentType.values.map((type) async {
        try {
          final latest = await componentDownloader!.fetchLatestVersion(type);
          final current = updated[type]!;
          final installedIdentity = current.sourceReleaseTag ?? current.version;
          final updateAvailable =
              current.isInstalled &&
              installedIdentity != null &&
              _isNewerOfficialRelease(type, latest, installedIdentity);
          updated[type] = current.copyWith(
            latestVersion: latest,
            updateAvailable: updateAvailable,
          );
        } catch (error, stackTrace) {
          AppDiagnostics.record(
            'components.update_check_failed',
            error: error,
            stackTrace: stackTrace,
            data: {'component': type.name},
          );
          failures.add('${type.name}: $error');
        }
      }),
    );
    emit(
      state.copyWith(
        components: updated,
        isCheckingUpdates: false,
        errorCode: failures.isEmpty || silent ? null : 'updateFailed',
        clearError: failures.isEmpty || silent,
      ),
    );
    if (recordCheck) {
      try {
        final updateCheckFile = _dataFile('last_update_check.txt');
        if (updateCheckFile != null) {
          await updateCheckFile.parent.create(recursive: true);
          await updateCheckFile.writeAsString(
            DateTime.now().toIso8601String(),
            flush: true,
          );
        }
      } catch (error, stackTrace) {
        AppDiagnostics.record(
          'components.update_timestamp_write_failed',
          error: error,
          stackTrace: stackTrace,
        );
      }
    }
  }

  String _normalizeReleaseTag(ComponentType type, String value) {
    final trimmed = value.trim();
    if (type == ComponentType.ffmpeg) return trimmed.toLowerCase();
    return trimmed
        .replaceFirst(RegExp(r'^v', caseSensitive: false), '')
        .toLowerCase();
  }

  bool _isNewerOfficialRelease(
    ComponentType type,
    String latest,
    String installed,
  ) {
    final normalizedLatest = _normalizeReleaseTag(type, latest);
    final normalizedInstalled = _normalizeReleaseTag(type, installed);
    if (normalizedLatest == normalizedInstalled) return false;

    // yt-dlp and Deno use ordered numeric release tags. Comparing the parts
    // prevents an older stable release from being presented as an upgrade
    // when a nightly build or stale legacy metadata has a later date/version.
    if (type == ComponentType.ytDlp || type == ComponentType.deno) {
      final latestParts = _numericVersionParts(normalizedLatest);
      final installedParts = _numericVersionParts(normalizedInstalled);
      if (latestParts != null && installedParts != null) {
        final length = latestParts.length > installedParts.length
            ? latestParts.length
            : installedParts.length;
        for (var index = 0; index < length; index++) {
          final latestPart = index < latestParts.length
              ? latestParts[index]
              : 0;
          final installedPart = index < installedParts.length
              ? installedParts[index]
              : 0;
          if (latestPart != installedPart) return latestPart > installedPart;
        }
        return false;
      }
    }

    // FFmpeg may intentionally migrate once from a legacy auto-build to the
    // stable release, whose tag is not comparable to an N-build identifier.
    return true;
  }

  List<int>? _numericVersionParts(String value) {
    if (!RegExp(r'^\d+(?:\.\d+)+$').hasMatch(value)) return null;
    return value.split('.').map(int.parse).toList(growable: false);
  }

  Future<bool> restorePrevious(ComponentType type) async {
    emit(state.copyWith(downloadingType: type, clearError: true));
    try {
      final restored = await componentManager.restorePrevious(type);
      await loadComponents();
      return restored;
    } catch (error, stackTrace) {
      AppDiagnostics.record(
        'components.rollback_failed',
        level: AppDiagnosticLevel.error,
        error: error,
        stackTrace: stackTrace,
        data: {'component': type.name},
      );
      emit(state.copyWith(errorCode: 'rollbackFailed'));
      return false;
    } finally {
      emit(state.copyWith(clearDownloadingType: true));
    }
  }

  Future<void> prepareForShutdown({
    required bool graceful,
    Duration gracefulTimeout = const Duration(seconds: 5),
  }) async {
    if (graceful && state.hasActiveOperation) {
      try {
        await stream
            .firstWhere((next) => !next.hasActiveOperation)
            .timeout(gracefulTimeout);
      } on TimeoutException {
        // Component installations are transactional and recover on next launch.
      }
    }
    componentDownloader?.close();
  }

  @override
  Future<void> close() {
    componentDownloader?.close();
    return super.close();
  }
}
