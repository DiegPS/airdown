import 'package:flutter/material.dart';

import '../../core/downloader/download_job.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../l10n/localization_extensions.dart';
import '../theme.dart';

class JobTile extends StatelessWidget {
  final DownloadJob job;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onCancel;
  final VoidCallback onRetry;
  final VoidCallback onRemove;
  final VoidCallback onOpenFolder;
  final VoidCallback? onOpenFile;
  final VoidCallback? onOpenInTools;

  const JobTile({
    super.key,
    required this.job,
    required this.onPause,
    required this.onResume,
    required this.onCancel,
    required this.onRetry,
    required this.onRemove,
    required this.onOpenFolder,
    this.onOpenFile,
    this.onOpenInTools,
  });

  Color _getStatusColor(BuildContext context) {
    switch (job.status) {
      case DownloadStatus.downloading:
        return AirDownTheme.of(context).accentTeal;
      case DownloadStatus.processing:
        return AirDownTheme.of(context).accentBlue;
      case DownloadStatus.verifying:
        return AirDownTheme.of(context).accentWarning;
      case DownloadStatus.completed:
        return AirDownTheme.of(context).accentSuccess;
      case DownloadStatus.skipped:
        return AirDownTheme.of(context).accentWarning;
      case DownloadStatus.failed:
        return AirDownTheme.of(context).accentError;
      case DownloadStatus.paused:
      case DownloadStatus.canceled:
      case DownloadStatus.queued:
      case DownloadStatus.fetchingMetadata:
        return AirDownTheme.of(context).textMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final statusColor = _getStatusColor(context);
    final isFinished = job.status.isFinished;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AirDownTheme.of(context).cardDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: job.status == DownloadStatus.downloading
              ? AirDownTheme.of(context).accentTeal.withAlpha(80)
              : AirDownTheme.of(context).borderSubtle,
          width: 1.0,
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Thumbnail, Title, Channel, and Status Pill
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Media Thumbnail
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: 96,
                  height: 54,
                  color: AirDownTheme.of(context).bgSurface,
                  child:
                      job.thumbnailUrl != null && job.thumbnailUrl!.isNotEmpty
                      ? Image.network(
                          job.thumbnailUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Icon(
                            Icons.movie_rounded,
                            color: AirDownTheme.of(context).textMuted,
                          ),
                        )
                      : Icon(
                          Icons.movie_rounded,
                          color: AirDownTheme.of(context).textMuted,
                        ),
                ),
              ),
              const SizedBox(width: 14),

              // Title and Meta Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      job.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AirDownTheme.of(context).textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (job.channel != null) ...[
                          Flexible(
                            child: Text(
                              job.channel!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontSize: 12,
                                color: AirDownTheme.of(context).textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '•',
                            style: TextStyle(
                              color: AirDownTheme.of(context).borderHighlight,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: AirDownTheme.of(context).cardDarkElevated,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            l10n.presetLabel(job.preset),
                            style: TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AirDownTheme.of(context).accentTeal,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Status Pill
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 3.5,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withAlpha(20),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: statusColor.withAlpha(60)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      switch (job.status) {
                        DownloadStatus.queued => l10n.statusQueued,
                        DownloadStatus.fetchingMetadata =>
                          l10n.statusFetchingMetadata,
                        DownloadStatus.downloading => l10n.statusDownloading,
                        DownloadStatus.processing => l10n.statusProcessing,
                        DownloadStatus.verifying => l10n.statusVerifying,
                        DownloadStatus.completed => l10n.statusCompleted,
                        DownloadStatus.skipped => l10n.statusSkipped,
                        DownloadStatus.failed => l10n.statusFailed,
                        DownloadStatus.paused => l10n.statusPaused,
                        DownloadStatus.canceled => l10n.statusCanceled,
                      },
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Clean Crisp Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 4,
              child:
                  job.status == DownloadStatus.queued ||
                      job.status == DownloadStatus.fetchingMetadata
                  ? LinearProgressIndicator(
                      backgroundColor: AirDownTheme.of(context).bgSurface,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AirDownTheme.of(context).accentTeal,
                      ),
                    )
                  : Stack(
                      children: [
                        Container(color: AirDownTheme.of(context).bgSurface),
                        FractionallySizedBox(
                          widthFactor: isFinished
                              ? 1.0
                              : job.progress.clamp(0.0, 1.0),
                          child: Container(
                            color: job.status == DownloadStatus.completed
                                ? AirDownTheme.of(context).accentSuccess
                                : (job.status == DownloadStatus.failed
                                      ? AirDownTheme.of(context).accentError
                                      : AirDownTheme.of(context).accentTeal),
                          ),
                        ),
                      ],
                    ),
            ),
          ),

          const SizedBox(height: 10),

          if (job.status == DownloadStatus.completed &&
              job.outputPaths.length > 1) ...[
            Row(
              children: [
                Icon(
                  Icons.folder_copy_outlined,
                  size: 14,
                  color: AirDownTheme.of(context).accentTeal,
                ),
                const SizedBox(width: 6),
                Text(
                  l10n.producedFileCount(job.outputPaths.length),
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AirDownTheme.of(context).textSecondary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    job.outputPaths
                        .skip(1)
                        .map((path) {
                          final normalized = path.replaceAll('\\\\', '/');
                          return normalized.split('/').last;
                        })
                        .take(3)
                        .join('  •  '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AirDownTheme.monoStyle(
                      context,
                      fontSize: 10,
                      color: AirDownTheme.of(context).textMuted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],

          // Bottom Telemetry (JetBrains Mono) & Control Buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Telemetry Info
              Row(
                children: [
                  Text(
                    job.formattedPercent,
                    style: AirDownTheme.monoStyle(
                      context,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AirDownTheme.of(context).textPrimary,
                    ),
                  ),
                  if (job.status == DownloadStatus.downloading) ...[
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AirDownTheme.of(context).bgSurface,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.speed_rounded,
                            size: 12,
                            color: AirDownTheme.of(context).accentTeal,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            job.formattedSpeed,
                            style: AirDownTheme.monoStyle(
                              context,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AirDownTheme.of(context).accentTeal,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'ETA: ${job.formattedEta}',
                      style: AirDownTheme.monoStyle(
                        context,
                        fontSize: 11,
                        color: AirDownTheme.of(context).textSecondary,
                      ),
                    ),
                  ],
                ],
              ),

              // Control Icons
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (job.status.isActive) ...[
                    _buildIconButton(
                      context,
                      icon: Icons.pause_rounded,
                      tooltip: l10n.pauseDownload,
                      color: AirDownTheme.of(context).textSecondary,
                      onPressed: onPause,
                    ),
                    _buildIconButton(
                      context,
                      icon: Icons.close_rounded,
                      tooltip: l10n.cancel,
                      color: AirDownTheme.of(context).accentError,
                      onPressed: onCancel,
                    ),
                  ] else if (job.status == DownloadStatus.paused) ...[
                    _buildIconButton(
                      context,
                      icon: Icons.play_arrow_rounded,
                      tooltip: l10n.resume,
                      color: AirDownTheme.of(context).accentTeal,
                      onPressed: onResume,
                    ),
                    _buildIconButton(
                      context,
                      icon: Icons.close_rounded,
                      tooltip: l10n.cancel,
                      color: AirDownTheme.of(context).accentError,
                      onPressed: onCancel,
                    ),
                  ] else if (job.status == DownloadStatus.failed ||
                      job.status == DownloadStatus.skipped) ...[
                    _buildIconButton(
                      context,
                      icon: Icons.refresh_rounded,
                      tooltip: l10n.retry,
                      color: AirDownTheme.of(context).accentTeal,
                      onPressed: onRetry,
                    ),
                    _buildIconButton(
                      context,
                      icon: Icons.delete_outline_rounded,
                      tooltip: l10n.delete,
                      color: AirDownTheme.of(context).textMuted,
                      onPressed: onRemove,
                    ),
                  ] else if (job.status == DownloadStatus.completed) ...[
                    if (onOpenFile != null)
                      _buildIconButton(
                        context,
                        icon: Icons.play_arrow_rounded,
                        tooltip: l10n.openFile,
                        color: AirDownTheme.of(context).accentSuccess,
                        onPressed: onOpenFile!,
                      ),
                    if (onOpenInTools != null)
                      _buildIconButton(
                        context,
                        icon: Icons.auto_fix_high_rounded,
                        tooltip: l10n.openInTools,
                        color: AirDownTheme.of(context).accentTeal,
                        onPressed: onOpenInTools!,
                      ),
                    _buildIconButton(
                      context,
                      icon: Icons.folder_open_rounded,
                      tooltip: l10n.openFolder,
                      color: AirDownTheme.of(context).accentTeal,
                      onPressed: onOpenFolder,
                    ),
                    _buildIconButton(
                      context,
                      icon: Icons.delete_outline_rounded,
                      tooltip: l10n.removeFromList,
                      color: AirDownTheme.of(context).textMuted,
                      onPressed: onRemove,
                    ),
                  ],
                ],
              ),
            ],
          ),

          // Error Notification
          if (job.error != null && job.error!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AirDownTheme.of(context).accentError.withAlpha(15),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: AirDownTheme.of(context).accentError.withAlpha(50),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 14,
                    color: AirDownTheme.of(context).accentError,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.errorLabel(
                        l10n.downloadFailure(job.errorCode, job.error!),
                      ),
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 12,
                        color: AirDownTheme.of(context).accentError,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildIconButton(
    BuildContext context, {
    required IconData icon,
    required String tooltip,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: onPressed,
          child: Container(
            padding: const EdgeInsets.all(5),
            margin: const EdgeInsets.only(left: 4),
            decoration: BoxDecoration(
              color: AirDownTheme.of(context).bgSurface,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AirDownTheme.of(context).borderSubtle),
            ),
            child: Icon(icon, size: 15, color: color),
          ),
        ),
      ),
    );
  }
}
