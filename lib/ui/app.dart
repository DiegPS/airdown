import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:window_manager/window_manager.dart';

import '../state/download_cubit.dart';
import '../state/tools_cubit.dart';
import '../state/component_cubit.dart';
import '../core/components/component_models.dart';
import '../core/components/process_runner.dart';
import '../core/platform/windows_activity_service.dart';
import '../l10n/generated/app_localizations.dart';
import 'theme.dart';
import 'views/home_view.dart';
import 'views/queue_view.dart';
import 'views/settings_view.dart';
import 'views/tools_view.dart';
import 'widgets/custom_title_bar.dart';

class AirDownAppRoot extends StatefulWidget {
  const AirDownAppRoot({super.key});

  @override
  State<AirDownAppRoot> createState() => _AirDownAppRootState();
}

class _AirDownAppRootState extends State<AirDownAppRoot> with WindowListener {
  int _selectedIndex = 0;
  bool _isDesktop = false;
  bool _isClosing = false;
  final Set<int> _focusedNavItems = <int>{};
  final WindowsActivityService _activityService =
      const WindowsActivityService();

  @override
  void initState() {
    super.initState();
    _configureCloseGuard();
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncSystemActivity());
  }

  Future<void> _configureCloseGuard() async {
    try {
      if (!Platform.environment.containsKey('FLUTTER_TEST') &&
          (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
        _isDesktop = true;
        windowManager.addListener(this);
        await windowManager.setPreventClose(true);
      }
    } catch (_) {
      _isDesktop = false;
    }
  }

  @override
  void dispose() {
    unawaited(_activityService.sync(active: false));
    if (_isDesktop) {
      windowManager.removeListener(this);
    }
    super.dispose();
  }

  void _syncSystemActivity() {
    if (!mounted) return;
    final downloadState = context.read<DownloadCubit>().state;
    final downloads = downloadState.jobs
        .where((job) => job.status.isActive)
        .toList();
    final tools = context.read<ToolsCubit>().state;
    final components = context.read<ComponentCubit>().state;
    final values = <double>[
      ...downloads.map((job) => job.progress.clamp(0.0, 1.0)),
      if (downloadState.isInspecting) 0,
      if (tools.isProcessing) tools.operationProgress.clamp(0.0, 1.0),
      if (tools.isAnalyzing) 0,
      if (components.hasActiveOperation)
        components.downloadProgress.clamp(0.0, 1.0),
    ];
    final active = values.isNotEmpty;
    final progress = active
        ? values.fold<double>(0, (total, value) => total + value) /
              values.length
        : null;
    unawaited(_activityService.sync(active: active, progress: progress));
  }

  @override
  void onWindowClose() {
    _requestClose();
  }

  @visibleForTesting
  Future<void> requestCloseForTesting() => _requestClose();

  Future<void> _requestClose() async {
    if (_isClosing || !mounted) return;

    final downloadCubit = context.read<DownloadCubit>();
    final queue = downloadCubit.queueService;
    final tools = context.read<ToolsCubit>();
    final components = context.read<ComponentCubit>();
    final l10n = AppLocalizations.of(context);
    var pauseJobs = true;
    final hasToolOperation =
        tools.state.isProcessing || tools.state.isAnalyzing;
    final hasInspection = downloadCubit.state.isInspecting;
    final hasComponentOperation = components.state.hasActiveOperation;
    final activeOperations = <String>[
      if (queue.hasActiveJobs) l10n.closeOperationDownloads,
      if (hasToolOperation) l10n.closeOperationMediaTool,
      if (hasInspection) l10n.closeOperationInspection,
      if (hasComponentOperation) l10n.closeOperationComponents,
    ];
    if (activeOperations.isNotEmpty) {
      final decision = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.activeOperationsTitle),
          content: Text(
            l10n.activeCloseOperationsMessage(activeOperations.join(', ')),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(l10n.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l10n.exitAnyway),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(l10n.pauseAndExit),
            ),
          ],
        ),
      );
      if (decision == null || !mounted) return;
      pauseJobs = decision;
    }

    _isClosing = true;
    try {
      await downloadCubit.cancelInspection();
      await tools.cancelActiveOperation();
      await components.prepareForShutdown(graceful: pauseJobs);
      await queue.shutdown(pauseJobs: pauseJobs);
      final processRunner = components.componentManager.processRunner;
      if (processRunner is TrackingProcessRunner) {
        await processRunner.terminateActiveProcesses(force: !pauseJobs);
      }
      if (_isDesktop) {
        await windowManager.setPreventClose(false);
        await windowManager.close();
      }
    } catch (error) {
      _isClosing = false;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.closeError(error.toString()))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return MultiBlocListener(
      listeners: [
        BlocListener<DownloadCubit, DownloadState>(
          listenWhen: (previous, current) =>
              previous.jobs != current.jobs ||
              previous.isInspecting != current.isInspecting,
          listener: (_, _) => _syncSystemActivity(),
        ),
        BlocListener<ToolsCubit, ToolsState>(
          listenWhen: (previous, current) =>
              previous.isProcessing != current.isProcessing ||
              previous.isAnalyzing != current.isAnalyzing ||
              previous.operationProgress != current.operationProgress,
          listener: (_, _) => _syncSystemActivity(),
        ),
        BlocListener<ComponentCubit, ComponentState>(
          listenWhen: (previous, current) =>
              previous.isLoading != current.isLoading ||
              previous.downloadingType != current.downloadingType ||
              previous.isCheckingUpdates != current.isCheckingUpdates ||
              previous.isDetectingHardware != current.isDetectingHardware ||
              previous.downloadProgress != current.downloadProgress,
          listener: (_, _) => _syncSystemActivity(),
        ),
      ],
      child: Scaffold(
        backgroundColor: AirDownTheme.of(context).bgObsidian,
        body: Column(
          children: [
            // Windows Frameless Title Bar
            CustomTitleBar(onCloseRequested: _requestClose),

            // Main App Workspace
            Expanded(
              child: Row(
                children: [
                  // Desktop Sidebar
                  BlocBuilder<DownloadCubit, DownloadState>(
                    builder: (context, state) {
                      final componentState = context
                          .watch<ComponentCubit>()
                          .state;
                      final allEnginesReady = ComponentType.values.every(
                        (type) =>
                            componentState.components[type]?.isInstalled ==
                            true,
                      );
                      final gpuReady =
                          componentState
                              .hardwareCapabilities
                              ?.hasGpuAcceleration ==
                          true;
                      return Container(
                        width: 220,
                        decoration: BoxDecoration(
                          color: AirDownTheme.of(context).bgSurface,
                          border: Border(
                            right: BorderSide(
                              color: AirDownTheme.of(context).borderSubtle,
                              width: 1,
                            ),
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(
                          vertical: 16,
                          horizontal: 10,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              child: Text(
                                l10n.navigation,
                                style: TextStyle(
                                  fontFamily: 'Plus Jakarta Sans',
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: AirDownTheme.of(context).textMuted,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),

                            // Nav Items
                            _buildNavItem(
                              index: 0,
                              icon: Icons.bolt_rounded,
                              label: l10n.downloads,
                            ),
                            const SizedBox(height: 4),
                            _buildNavItem(
                              index: 1,
                              icon: Icons.layers_rounded,
                              label: l10n.queue,
                              badgeCount: state.activeCount,
                            ),
                            const SizedBox(height: 4),
                            _buildNavItem(
                              index: 2,
                              icon: Icons.auto_fix_high_rounded,
                              label: l10n.tools,
                            ),
                            const SizedBox(height: 4),
                            _buildNavItem(
                              index: 3,
                              icon: Icons.tune_rounded,
                              label: l10n.components,
                            ),

                            const Spacer(),

                            // Storage / System Health Card
                            Tooltip(
                              message: l10n.openComponents,
                              child: Semantics(
                                button: true,
                                label: l10n.openComponents,
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(10),
                                    onTap: () =>
                                        setState(() => _selectedIndex = 3),
                                    child: Container(
                                      constraints: const BoxConstraints(
                                        minHeight: 64,
                                      ),
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: AirDownTheme.of(context)
                                            .cardDark,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: AirDownTheme.of(context)
                                              .borderSubtle,
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Container(
                                                width: 7,
                                                height: 7,
                                                decoration: BoxDecoration(
                                                  color:
                                                      componentState.isLoading
                                                      ? AirDownTheme.of(context)
                                                            .accentWarning
                                                      : (allEnginesReady
                                                            ? AirDownTheme.of(
                                                                context,
                                                              ).accentSuccess
                                                            : AirDownTheme.of(
                                                                context,
                                                              ).accentError),
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  componentState.isLoading
                                                      ? l10n.enginesLoading
                                                      : (allEnginesReady
                                                            ? l10n.enginesReady
                                                            : l10n.enginesMissing),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontFamily:
                                                        'Plus Jakarta Sans',
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w700,
                                                    color: AirDownTheme.of(
                                                      context,
                                                    ).textPrimary,
                                                  ),
                                                ),
                                              ),
                                              Icon(
                                                Icons.chevron_right_rounded,
                                                size: 16,
                                                color: AirDownTheme.of(context)
                                                    .textMuted,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            !allEnginesReady
                                                ? l10n.installRequiredEngines
                                                : (gpuReady
                                                      ? l10n.gpuAvailable
                                                      : l10n.cpuProcessingAvailable),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontFamily: 'Plus Jakarta Sans',
                                              fontSize: 11,
                                              color: AirDownTheme.of(context)
                                                  .textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),

                  // Main View Area
                  Expanded(
                    child: IndexedStack(
                      index: _selectedIndex,
                      children: [
                        HomeView(
                          onNavigateToQueue: () {
                            setState(() {
                              _selectedIndex = 1;
                            });
                          },
                          onNavigateToComponents: () {
                            setState(() {
                              _selectedIndex = 3;
                            });
                          },
                        ),
                        QueueView(
                          onNavigateToDownloads: () {
                            setState(() {
                              _selectedIndex = 0;
                            });
                          },
                          onNavigateToTools: (filePath) {
                            setState(() {
                              _selectedIndex = 2;
                            });
                          },
                        ),
                        const ToolsView(),
                        const SettingsView(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required String label,
    int badgeCount = 0,
  }) {
    final isSelected = _selectedIndex == index;
    final isFocused = _focusedNavItems.contains(index);

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: ExcludeSemantics(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            focusColor: Colors.transparent,
            onFocusChange: (focused) {
              setState(() {
                if (focused) {
                  _focusedNavItems.add(index);
                } else {
                  _focusedNavItems.remove(index);
                }
              });
            },
            onTap: () {
              setState(() {
                _selectedIndex = index;
              });
            },
            child: AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 100),
              constraints: const BoxConstraints(minHeight: 40),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected
                    ? AirDownTheme.of(context).cardDarkElevated
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isFocused
                      ? AirDownTheme.of(context).accentTeal
                      : isSelected
                      ? AirDownTheme.of(context).borderMedium
                      : Colors.transparent,
                  width: 1.5,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    icon,
                    size: 18,
                    color: isSelected
                        ? AirDownTheme.of(context).accentTeal
                        : AirDownTheme.of(context).textSecondary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 13,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isSelected
                            ? AirDownTheme.of(context).textPrimary
                            : AirDownTheme.of(context).textSecondary,
                      ),
                    ),
                  ),
                  if (badgeCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: AirDownTheme.of(context).accentTeal,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$badgeCount',
                        style: AirDownTheme.monoStyle(
                          context,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF051714),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
