import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/components/component_downloader.dart';
import '../core/components/component_manager.dart';
import '../core/components/component_models.dart';
import '../core/components/hardware_capability_detector.dart';

class ComponentState extends Equatable {
  final Map<ComponentType, ComponentInfo> components;
  final HardwareCapabilities? hardwareCapabilities;
  final bool isLoading;
  final double downloadProgress; // 0.0 to 1.0
  final ComponentType? downloadingType;
  final String? error;
  final bool isCheckingUpdates;

  const ComponentState({
    required this.components,
    this.hardwareCapabilities,
    this.isLoading = false,
    this.downloadProgress = 0.0,
    this.downloadingType,
    this.error,
    this.isCheckingUpdates = false,
  });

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
    bool? isCheckingUpdates,
    bool clearError = false,
    bool clearDownloadingType = false,
  }) {
    return ComponentState(
      components: components ?? this.components,
      hardwareCapabilities: hardwareCapabilities ?? this.hardwareCapabilities,
      isLoading: isLoading ?? this.isLoading,
      downloadProgress: downloadProgress ?? this.downloadProgress,
      downloadingType: clearDownloadingType
          ? null
          : (downloadingType ?? this.downloadingType),
      error: clearError ? null : (error ?? this.error),
      isCheckingUpdates: isCheckingUpdates ?? this.isCheckingUpdates,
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
    isCheckingUpdates,
  ];
}

class ComponentCubit extends Cubit<ComponentState> {
  final ComponentManager componentManager;
  final ComponentDownloader? componentDownloader;
  final HardwareCapabilityDetector hardwareCapabilityDetector;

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
    if (checkUpdates && !isClosed) {
      await checkForUpdates(silent: true);
    }
  }

  Future<void> loadComponents({
    Set<ComponentType> clearUpdateStateFor = const {},
  }) async {
    emit(state.copyWith(isLoading: true, clearError: true));

    try {
      await componentManager.recoverInterruptedInstallations();
    } catch (_) {
      // Loading must remain available even if recovery cannot inspect a slot.
    }

    final updated = Map<ComponentType, ComponentInfo>.from(state.components);
    HardwareCapabilities? caps;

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
      } catch (_) {}
      final clearUpdate = clearUpdateStateFor.contains(type);
      final installedIdentity = metadata?.sourceReleaseTag ?? version;
      final refreshedUpdateAvailable =
          !clearUpdate &&
              isInstalled &&
              current.latestVersion != null &&
              installedIdentity != null
          ? _normalizeReleaseTag(type, installedIdentity) !=
                _normalizeReleaseTag(type, current.latestVersion!)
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
        try {
          caps = await hardwareCapabilityDetector.detectCapabilities(path);
        } catch (_) {}
      }
    }

    emit(
      state.copyWith(
        components: updated,
        hardwareCapabilities: caps,
        isLoading: false,
      ),
    );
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
    } catch (e) {
      emit(
        state.copyWith(
          error: 'Error al instalar ${type.name}: $e',
          clearDownloadingType: true,
        ),
      );
      return false;
    } finally {
      emit(state.copyWith(clearDownloadingType: true, downloadProgress: 0.0));
    }
  }

  Future<void> checkForUpdates({bool silent = false}) async {
    emit(state.copyWith(isCheckingUpdates: true, clearError: true));
    final updated = Map<ComponentType, ComponentInfo>.from(state.components);
    final failures = <String>[];
    await Future.wait(
      ComponentType.values.map((type) async {
        try {
          final latest = await componentDownloader!.fetchLatestVersion(type);
          final current = updated[type]!;
          final installedIdentity = current.sourceReleaseTag ?? current.version;
          final sameRelease =
              installedIdentity != null &&
              _normalizeReleaseTag(type, installedIdentity) ==
                  _normalizeReleaseTag(type, latest);
          updated[type] = current.copyWith(
            latestVersion: latest,
            updateAvailable: current.isInstalled && !sameRelease,
          );
        } catch (error) {
          failures.add('${type.name}: $error');
        }
      }),
    );
    emit(
      state.copyWith(
        components: updated,
        isCheckingUpdates: false,
        error: failures.isEmpty || silent
            ? null
            : 'Algunas versiones no se pudieron consultar: ${failures.join(' | ')}',
        clearError: failures.isEmpty || silent,
      ),
    );
  }

  String _normalizeReleaseTag(ComponentType type, String value) {
    final trimmed = value.trim();
    if (type == ComponentType.ffmpeg) return trimmed.toLowerCase();
    return trimmed
        .replaceFirst(RegExp(r'^v', caseSensitive: false), '')
        .toLowerCase();
  }

  Future<bool> restorePrevious(ComponentType type) async {
    emit(state.copyWith(downloadingType: type, clearError: true));
    try {
      final restored = await componentManager.restorePrevious(type);
      await loadComponents();
      return restored;
    } catch (error) {
      emit(state.copyWith(error: 'No se pudo restaurar ${type.name}: $error'));
      return false;
    } finally {
      emit(state.copyWith(clearDownloadingType: true));
    }
  }

  @override
  Future<void> close() {
    componentDownloader?.close();
    return super.close();
  }
}
