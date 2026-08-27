import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/downloader/download_job.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/download_cubit.dart';
import '../../state/tools_cubit.dart';
import '../theme.dart';
import '../widgets/job_tile.dart';

enum QueueFilter { all, active, completed, failed }

class QueueView extends StatefulWidget {
  final void Function(String filePath)? onNavigateToTools;
  final VoidCallback? onNavigateToDownloads;

  const QueueView({
    super.key,
    this.onNavigateToTools,
    this.onNavigateToDownloads,
  });

  @override
  State<QueueView> createState() => _QueueViewState();
}

class _QueueViewState extends State<QueueView> {
  QueueFilter _filter = QueueFilter.all;

  void _openFileLocation(String filePath) async {
    try {
      final dir = File(filePath).parent;
      final opened =
          await dir.exists() &&
          await canLaunchUrl(Uri.directory(dir.path)) &&
          await launchUrl(Uri.directory(dir.path));
      if (!opened && mounted) _showOpenFailure(folder: true);
    } catch (_) {
      if (mounted) _showOpenFailure(folder: true);
    }
  }

  Future<void> _openFile(String filePath) async {
    try {
      final file = File(filePath);
      final uri = Uri.file(file.path, windows: Platform.isWindows);
      final opened =
          await file.exists() &&
          await canLaunchUrl(uri) &&
          await launchUrl(uri);
      if (!opened && mounted) _showOpenFailure(folder: false);
    } catch (_) {
      if (mounted) _showOpenFailure(folder: false);
    }
  }

  void _showOpenFailure({required bool folder}) {
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(folder ? l10n.openFolderFailed : l10n.openFileFailed),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<DownloadCubit, DownloadState>(
      listenWhen: (previous, current) =>
          previous.historySaveFailureCount != current.historySaveFailureCount,
      listener: (context, state) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).historySaveError),
          ),
        );
      },
      builder: (context, state) {
        final downloadCubit = context.read<DownloadCubit>();
        final l10n = AppLocalizations.of(context);

        final filteredJobs = state.jobs.where((j) {
          switch (_filter) {
            case QueueFilter.all:
              return true;
            case QueueFilter.active:
              return j.status.isActive ||
                  j.status == DownloadStatus.queued ||
                  j.status == DownloadStatus.paused;
            case QueueFilter.completed:
              return j.status == DownloadStatus.completed ||
                  j.status == DownloadStatus.skipped;
            case QueueFilter.failed:
              return j.status == DownloadStatus.failed;
          }
        }).toList();

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header & Stats
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.downloadQueue,
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: AirDownTheme.of(context).textPrimary,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        l10n.queueStats(
                          state.activeCount,
                          state.completedCount,
                          state.jobs.length,
                        ),
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 12,
                          color: AirDownTheme.of(context).textSecondary,
                        ),
                      ),
                    ],
                  ),
                  if (state.completedCount > 0)
                    OutlinedButton.icon(
                      icon: const Icon(
                        Icons.cleaning_services_rounded,
                        size: 15,
                      ),
                      label: Text(l10n.clearCompleted),
                      onPressed: () {
                        downloadCubit.clearCompleted();
                      },
                    ),
                ],
              ),

              const SizedBox(height: 20),

              // Filter Pills (Custom overflow-safe chips)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: QueueFilter.values.map((f) {
                  final isSelected = _filter == f;
                  int count = 0;
                  if (f == QueueFilter.all) count = state.jobs.length;
                  if (f == QueueFilter.active) {
                    count = state.jobs
                        .where(
                          (job) =>
                              job.status.isActive ||
                              job.status == DownloadStatus.queued ||
                              job.status == DownloadStatus.paused,
                        )
                        .length;
                  }
                  if (f == QueueFilter.completed) count = state.completedCount;
                  if (f == QueueFilter.failed) {
                    count = state.jobs
                        .where((j) => j.status == DownloadStatus.failed)
                        .length;
                  }

                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () {
                        setState(() {
                          _filter = f;
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 100),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AirDownTheme.of(context).accentTeal
                                    .withAlpha(20)
                              : AirDownTheme.of(context).cardDark,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isSelected
                                ? AirDownTheme.of(context).accentTeal
                                : Colors.transparent,
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              switch (f) {
                                QueueFilter.all => l10n.filterAll,
                                QueueFilter.active => l10n.filterActive,
                                QueueFilter.completed => l10n.filterCompleted,
                                QueueFilter.failed => l10n.filterFailed,
                              },
                              style: TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontSize: 12,
                                color: isSelected
                                    ? AirDownTheme.of(context).accentTeal
                                    : AirDownTheme.of(context).textSecondary,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AirDownTheme.of(context).accentTeal
                                          .withAlpha(35)
                                    : AirDownTheme.of(context).bgSurface,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '$count',
                                style: AirDownTheme.monoStyle(
                                  context,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: isSelected
                                      ? AirDownTheme.of(context).accentTeal
                                      : AirDownTheme.of(context).textMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 20),

              // Jobs List or Illustrated Empty State
              Expanded(
                child: filteredJobs.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: AirDownTheme.of(context).cardDark,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AirDownTheme.of(context).borderSubtle,
                                ),
                              ),
                              child: Icon(
                                _filter == QueueFilter.completed
                                    ? Icons.done_all_rounded
                                    : Icons.inbox_rounded,
                                size: 40,
                                color: AirDownTheme.of(context).textMuted,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              _filter == QueueFilter.all
                                  ? l10n.emptyQueue
                                  : l10n.emptyFilter,
                              style: TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AirDownTheme.of(context).textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _filter == QueueFilter.all
                                  ? l10n.emptyQueueHint
                                  : l10n.emptyFilterHint,
                              style: TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontSize: 12,
                                color: AirDownTheme.of(context).textSecondary,
                              ),
                            ),
                            if (_filter == QueueFilter.all &&
                                widget.onNavigateToDownloads != null) ...[
                              const SizedBox(height: 14),
                              ElevatedButton.icon(
                                onPressed: widget.onNavigateToDownloads,
                                icon: const Icon(
                                  Icons.add_link_rounded,
                                  size: 18,
                                ),
                                label: Text(l10n.goToDownloads),
                              ),
                            ],
                          ],
                        ),
                      )
                    : (_filter == QueueFilter.all
                          ? ReorderableListView.builder(
                              itemCount: filteredJobs.length,
                              onReorderItem:
                                  downloadCubit.queueService.reorderJobs,
                              buildDefaultDragHandles: true,
                              itemBuilder: (context, index) {
                                final job = filteredJobs[index];
                                return JobTile(
                                  key: ValueKey(job.id),
                                  job: job,
                                  onPause: () => downloadCubit.pauseJob(job.id),
                                  onResume: () =>
                                      downloadCubit.resumeJob(job.id),
                                  onCancel: () =>
                                      downloadCubit.cancelJob(job.id),
                                  onRetry: () => downloadCubit.retryJob(job.id),
                                  onRemove: () =>
                                      downloadCubit.removeJob(job.id),
                                  onOpenFolder: () => _openFileLocation(
                                    job.outputPaths.length > 1
                                        ? job.outputPaths[1]
                                        : job.outputPath,
                                  ),
                                  onOpenFile: () => _openFile(job.outputPath),
                                  onOpenInTools: () {
                                    context
                                        .read<ToolsCubit>()
                                        .selectAndAnalyzeFile(job.outputPath);
                                    widget.onNavigateToTools?.call(
                                      job.outputPath,
                                    );
                                  },
                                );
                              },
                            )
                          : ListView.builder(
                              itemCount: filteredJobs.length,
                              itemBuilder: (context, index) {
                                final job = filteredJobs[index];
                                return JobTile(
                                  key: ValueKey(job.id),
                                  job: job,
                                  onPause: () => downloadCubit.pauseJob(job.id),
                                  onResume: () =>
                                      downloadCubit.resumeJob(job.id),
                                  onCancel: () =>
                                      downloadCubit.cancelJob(job.id),
                                  onRetry: () => downloadCubit.retryJob(job.id),
                                  onRemove: () =>
                                      downloadCubit.removeJob(job.id),
                                  onOpenFolder: () => _openFileLocation(
                                    job.outputPaths.length > 1
                                        ? job.outputPaths[1]
                                        : job.outputPath,
                                  ),
                                  onOpenFile: () => _openFile(job.outputPath),
                                  onOpenInTools: () {
                                    context
                                        .read<ToolsCubit>()
                                        .selectAndAnalyzeFile(job.outputPath);
                                    widget.onNavigateToTools?.call(
                                      job.outputPath,
                                    );
                                  },
                                );
                              },
                            )),
              ),
            ],
          ),
        );
      },
    );
  }
}
