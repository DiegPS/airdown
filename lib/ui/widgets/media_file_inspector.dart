import 'package:flutter/material.dart';

import '../../core/tools/media_analysis_model.dart';
import '../../l10n/generated/app_localizations.dart';
import '../theme.dart';

class MediaFileInspector extends StatelessWidget {
  final MediaFileAnalysis analysis;

  const MediaFileInspector({super.key, required this.analysis});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final a = analysis;
    return Container(
      decoration: BoxDecoration(
        color: AirDownTheme.of(context).cardDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AirDownTheme.of(context).borderMedium),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AirDownTheme.of(context).accentTeal.withAlpha(20),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  a.isVideo ? Icons.movie_outlined : Icons.audiotrack_outlined,
                  color: AirDownTheme.of(context).accentTeal,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      a.fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AirDownTheme.of(context).textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      a.filePath,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AirDownTheme.monoStyle(
                        context,
                        fontSize: 10,
                        color: AirDownTheme.of(context).textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AirDownTheme.of(context).accentTeal.withAlpha(20),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AirDownTheme.of(context).accentTeal.withAlpha(60),
                  ),
                ),
                child: Text(
                  a.formattedSize,
                  style: AirDownTheme.monoStyle(
                    context,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AirDownTheme.of(context).accentTeal,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(color: AirDownTheme.of(context).borderSubtle, height: 1),
          const SizedBox(height: 16),
          Wrap(
            spacing: 16,
            runSpacing: 12,
            children: [
              _metric(
                context,
                l10n.duration,
                a.formattedDuration,
                Icons.timer_outlined,
              ),
              if (a.containerFormat != null)
                _metric(
                  context,
                  l10n.container,
                  a.containerFormat!,
                  Icons.folder_zip_outlined,
                ),
              if (a.videoResolution != null)
                _metric(
                  context,
                  l10n.resolution,
                  '${a.videoResolution} @ ${a.fps != null ? (a.fps! % 1 == 0 ? a.fps!.toInt() : a.fps) : '—'} FPS',
                  Icons.tv_rounded,
                ),
              if (a.videoCodec != null)
                _metric(
                  context,
                  l10n.videoCodec,
                  '${a.videoCodec} (${a.videoBitrateKbps ?? '—'} kbps)',
                  Icons.videocam_outlined,
                ),
              if (a.audioCodec != null)
                _metric(
                  context,
                  l10n.audioCodec,
                  '${a.audioCodec} (${a.audioSampleRate?.toString() ?? '—'} Hz)',
                  Icons.audiotrack_outlined,
                ),
              if (a.audioTracks.isNotEmpty)
                _metric(
                  context,
                  l10n.audioTracks,
                  l10n.trackCount(a.audioTracks.length),
                  Icons.queue_music_rounded,
                ),
              if (a.subtitleTracks.isNotEmpty)
                _metric(
                  context,
                  l10n.subtitles,
                  l10n.trackCount(a.subtitleTracks.length),
                  Icons.subtitles_outlined,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metric(
    BuildContext context,
    String label,
    String value,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AirDownTheme.of(context).bgSurface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AirDownTheme.of(context).borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AirDownTheme.of(context).accentTeal),
          const SizedBox(width: 6),
          Text(
            '$label: ',
            style: TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 11,
              color: AirDownTheme.of(context).textSecondary,
            ),
          ),
          Text(
            value,
            style: AirDownTheme.monoStyle(
              context,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AirDownTheme.of(context).textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
