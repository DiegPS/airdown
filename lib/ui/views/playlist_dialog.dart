import 'package:flutter/material.dart';

import '../../core/downloader/media_info.dart';
import '../../core/downloader/preset_engine.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../l10n/localization_extensions.dart';
import '../theme.dart';

class PlaylistDialog extends StatefulWidget {
  final MediaInfo playlistMedia;
  final Function(
    List<PlaylistEntry> selected,
    Preset preset, {
    bool concatPlaylist,
  })
  onStartDownload;

  const PlaylistDialog({
    super.key,
    required this.playlistMedia,
    required this.onStartDownload,
  });

  @override
  State<PlaylistDialog> createState() => _PlaylistDialogState();
}

class _PlaylistDialogState extends State<PlaylistDialog> {
  late List<PlaylistEntry> _entries;
  late Set<String> _selectedIds;
  Preset _selectedPreset = Preset.videoCompatibility1080p;
  bool _concatPlaylist = false;

  @override
  void initState() {
    super.initState();
    _entries = widget.playlistMedia.playlistEntries ?? [];
    _selectedIds = _entries.map((e) => e.id).toSet();
  }

  void _toggleAll(bool select) {
    setState(() {
      if (select) {
        _selectedIds = _entries.map((e) => e.id).toSet();
      } else {
        _selectedIds.clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final selectedEntries = _entries
        .where((e) => _selectedIds.contains(e.id))
        .toList();

    return Dialog(
      backgroundColor: AirDownTheme.of(context).bgSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AirDownTheme.of(context).borderMedium),
      ),
      child: Container(
        width: 680,
        height: 600,
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.playlistMedia.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AirDownTheme.of(context).textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        l10n.playlistAvailableVideos(
                          widget.playlistMedia.uploader ?? 'Playlist',
                          _entries.length,
                        ),
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 12,
                          color: AirDownTheme.of(context).textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: AirDownTheme.of(context).textSecondary,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),

            const SizedBox(height: 14),
            Divider(color: AirDownTheme.of(context).borderSubtle, height: 1),
            const SizedBox(height: 12),

            // Preset & Selection Controls
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    TextButton(
                      onPressed: () => _toggleAll(true),
                      child: Text(
                        l10n.selectAll,
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          color: AirDownTheme.of(context).accentTeal,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    TextButton(
                      onPressed: () => _toggleAll(false),
                      child: Text(
                        l10n.deselectAll,
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          color: AirDownTheme.of(context).textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),

                // Preset selector
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AirDownTheme.of(context).cardDark,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AirDownTheme.of(context).borderSubtle,
                      width: 1.5,
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<Preset>(
                      value: _selectedPreset,
                      isDense: true,
                      icon: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: AirDownTheme.of(context).accentTeal,
                      ),
                      dropdownColor: AirDownTheme.of(context).cardDarkElevated,
                      borderRadius: BorderRadius.circular(10),
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AirDownTheme.of(context).textPrimary,
                      ),
                      items: Preset.standardPresets.map((p) {
                        return DropdownMenuItem<Preset>(
                          value: p,
                          child: Text(
                            l10n.presetLabel(p),
                            style: TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AirDownTheme.of(context).textPrimary,
                            ),
                          ),
                        );
                      }).toList(),
                      onChanged: (newPreset) {
                        if (newPreset != null) {
                          setState(() {
                            _selectedPreset = newPreset;
                          });
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Concat option switch
            Row(
              children: [
                Semantics(
                  label: l10n.concatPlaylistDescription,
                  toggled: _concatPlaylist,
                  child: Checkbox(
                    value: _concatPlaylist,
                    activeColor: AirDownTheme.of(context).accentTeal,
                    checkColor: const Color(0xFF051714),
                    onChanged: (val) =>
                        setState(() => _concatPlaylist = val ?? false),
                  ),
                ),
                const SizedBox(width: 4),
                InkWell(
                  onTap: () =>
                      setState(() => _concatPlaylist = !_concatPlaylist),
                  child: Text(
                    l10n.concatPlaylistDescription,
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 12,
                      color: AirDownTheme.of(context).textPrimary,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Entries List
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: AirDownTheme.of(context).cardDark,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AirDownTheme.of(context).borderSubtle,
                  ),
                ),
                child: ListView.separated(
                  itemCount: _entries.length,
                  separatorBuilder: (context, index) => Divider(
                    color: AirDownTheme.of(context).borderSubtle,
                    height: 1,
                  ),
                  itemBuilder: (context, index) {
                    final entry = _entries[index];
                    final isSelected = _selectedIds.contains(entry.id);

                    return CheckboxListTile(
                      value: isSelected,
                      activeColor: AirDownTheme.of(context).accentTeal,
                      checkColor: const Color(0xFF051714),
                      title: Text(
                        '${(index + 1).toString().padLeft(2, '0')}. ${entry.title}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 13,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.normal,
                          color: isSelected
                              ? AirDownTheme.of(context).textPrimary
                              : AirDownTheme.of(context).textSecondary,
                        ),
                      ),
                      subtitle: entry.durationSeconds != null
                          ? Text(
                              '${(entry.durationSeconds! ~/ 60)}:${(entry.durationSeconds! % 60).toString().padLeft(2, '0')}',
                              style: AirDownTheme.monoStyle(
                                context,
                                fontSize: 11,
                                color: AirDownTheme.of(context).textMuted,
                              ),
                            )
                          : null,
                      onChanged: (val) {
                        setState(() {
                          if (val == true) {
                            _selectedIds.add(entry.id);
                          } else {
                            _selectedIds.remove(entry.id);
                          }
                        });
                      },
                    );
                  },
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Bottom action
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l10n.selectedVideosCount(
                    _selectedIds.length,
                    _entries.length,
                  ),
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 12,
                    color: AirDownTheme.of(context).textSecondary,
                  ),
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.download_rounded, size: 16),
                  label: Text(
                    _concatPlaylist
                        ? l10n.joinAndDownloadVideos(_selectedIds.length)
                        : l10n.downloadVideos(_selectedIds.length),
                  ),
                  onPressed: _selectedIds.isNotEmpty
                      ? () {
                          Navigator.of(context).pop();
                          widget.onStartDownload(
                            selectedEntries,
                            _selectedPreset,
                            concatPlaylist: _concatPlaylist,
                          );
                        }
                      : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
