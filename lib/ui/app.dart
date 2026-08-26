import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:window_manager/window_manager.dart';

import '../state/download_cubit.dart';
import '../state/tools_cubit.dart';
import '../state/component_cubit.dart';
import '../core/components/component_models.dart';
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
    final downloads = context
        .read<DownloadCubit>()
        .state
        .jobs
        .where((job) => job.status.isActive)
        .toList();
    final tools = context.read<ToolsCubit>().state;
    final values = <double>[
      ...downloads.map((job) => job.progress.clamp(0.0, 1.0)),
      if (tools.isProcessing) tools.operationProgress.clamp(0.0, 1.0),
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

  Future<void> _requestClose() async {
    if (_isClosing || !mounted) return;

    final queue = context.read<DownloadCubit>().queueService;
    final tools = context.read<ToolsCubit>();
    final l10n = AppLocalizations.of(context);
    var pauseJobs = true;
    final hasToolOperation = tools.state.isProcessing;
    if (queue.hasActiveJobs || hasToolOperation) {
      final decision = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: Text(
            hasToolOperation
                ? l10n.activeOperationsTitle
                : l10n.activeDownloadsTitle,
          ),
          content: Text(
            hasToolOperation && queue.hasActiveJobs
                ? l10n.activeDownloadsAndToolMessage(queue.activeJobsCount)
                : (hasToolOperation
                      ? l10n.activeToolOperationMessage
                      : (queue.activeJobsCount == 1
                            ? l10n.oneActiveDownloadMessage
                            : l10n.manyActiveDownloadsMessage(
                                queue.activeJobsCount,
                              ))),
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
      await tools.cancelActiveOperation();
      await queue.shutdown(pauseJobs: pauseJobs);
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
          listenWhen: (previous, current) => previous.jobs != current.jobs,
          listener: (_, _) => _syncSystemActivity(),
        ),
        BlocListener<ToolsCubit, ToolsState>(
          listenWhen: (previous, current) =>
              previous.isProcessing != current.isProcessing ||
              previous.operationProgress != current.operationProgress,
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
                                style: GoogleFonts.plusJakartaSans(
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
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AirDownTheme.of(context).cardDark,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: AirDownTheme.of(context).borderSubtle,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 7,
                                        height: 7,
                                        decoration: BoxDecoration(
                                          color: componentState.isLoading
                                              ? AirDownTheme.of(context)
                                                    .accentWarning
                                              : (allEnginesReady
                                                    ? AirDownTheme.of(context)
                                                          .accentSuccess
                                                    : AirDownTheme.of(context)
                                                          .accentError),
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
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: AirDownTheme.of(context)
                                                .textPrimary,
                                          ),
                                        ),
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
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11,
                                      color: AirDownTheme.of(context).textMuted,
                                    ),
                                  ),
                                ],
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
                        ),
                        QueueView(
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

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () {
          setState(() {
            _selectedIndex = index;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? AirDownTheme.of(context).cardDarkElevated
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected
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
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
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
    );
  }
}
