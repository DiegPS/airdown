import 'package:flutter/material.dart';

import '../../core/downloader/media_info.dart';
import '../../core/downloader/preset_engine.dart';
import '../../core/tools/media_input_validator.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../l10n/localization_extensions.dart';
import '../theme.dart';

class MediaPreviewCard extends StatefulWidget {
  final MediaInfo mediaInfo;
  final Function(
    Preset preset, {
    bool embedSubtitles,
    bool burnSubtitles,
    String? subtitleLanguages,
    bool sponsorblockRemove,
    String? downloadSection,
    int concurrentFragments,
    bool splitChapters,
    String? customFormatSelector,
    bool audioMultiStreams,
    String? selectedAudioLanguage,
    String? playlistItems,
    String? matchFilters,
  })
  onDownloadSingle;
  final VoidCallback onOpenPlaylist;
  final VoidCallback onClose;
  final bool initialEmbedSubtitles;
  final bool initialSponsorBlock;
  final String initialSubtitleLanguages;
  final int initialConcurrentFragments;

  const MediaPreviewCard({
    super.key,
    required this.mediaInfo,
    required this.onDownloadSingle,
    required this.onOpenPlaylist,
    required this.onClose,
    this.initialEmbedSubtitles = false,
    this.initialSponsorBlock = false,
    this.initialSubtitleLanguages = 'es,en.*',
    this.initialConcurrentFragments = 4,
  });

  @override
  State<MediaPreviewCard> createState() => _MediaPreviewCardState();
}

class _MediaPreviewCardState extends State<MediaPreviewCard> {
  Preset _selectedPreset = Preset.videoCompatibility1080p;
  bool _isVideoTab = true;

  // Advanced Options State
  bool _showAdvancedOptions = false;
  bool _embedSubtitles = false;
  bool _burnSubtitles = false;
  String _selectedSubtitleLang = 'es,en.*';
  bool _sponsorblockRemove = false;
  bool _splitChapters = false;
  bool _enableTimeCut = false;
  final TextEditingController _startTimeController = TextEditingController();
  final TextEditingController _endTimeController = TextEditingController();
  int _turboFragments = 4;

  // Multiaudio State
  bool _audioMultiStreams = false;
  String _selectedAudioLanguage = 'default';

  // Playlist Filter State
  final TextEditingController _playlistRangeController =
      TextEditingController();
  bool _excludeLiveStreams = false;

  // Custom Tracks Selector
  bool _enableCustomFormat = false;
  String? _selectedVideoFormatId;
  String? _selectedAudioFormatId;
  MediaInputValidationError? _validationError;

  @override
  void initState() {
    super.initState();
    _applyGlobalDefaults();
  }

  @override
  void didUpdateWidget(covariant MediaPreviewCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mediaInfo.id != widget.mediaInfo.id ||
        oldWidget.mediaInfo.url != widget.mediaInfo.url) {
      _applyGlobalDefaults();
    }
  }

  void _applyGlobalDefaults() {
    _selectedPreset = Preset.videoCompatibility1080p;
    _isVideoTab = true;
    _showAdvancedOptions = false;
    _embedSubtitles = widget.initialEmbedSubtitles;
    _burnSubtitles = false;
    _sponsorblockRemove = widget.initialSponsorBlock;
    _selectedSubtitleLang = switch (widget.initialSubtitleLanguages) {
      'es,en' => 'es,en.*',
      'es' => 'es.*',
      'en' => 'en.*',
      final value when {'es,en.*', 'es.*', 'en.*', 'all'}.contains(value) =>
        value,
      _ => 'es,en.*',
    };
    _turboFragments = widget.initialConcurrentFragments;
    _splitChapters = false;
    _enableTimeCut = false;
    _startTimeController.clear();
    _endTimeController.clear();
    _audioMultiStreams = false;
    _selectedAudioLanguage = 'default';
    _playlistRangeController.clear();
    _excludeLiveStreams = false;
    _enableCustomFormat = false;
    _selectedVideoFormatId = null;
    _selectedAudioFormatId = null;
    _validationError = null;
  }

  MediaInputValidationError? _validateAdvancedOptions() {
    if (_enableTimeCut) {
      final rangeError = MediaInputValidator.validateRange(
        _startTimeController.text,
        _endTimeController.text,
      );
      if (rangeError != null) return rangeError;
    }
    if (widget.mediaInfo.isPlaylist) {
      return MediaInputValidator.validatePlaylistRange(
        _playlistRangeController.text,
      );
    }
    return null;
  }

  String _validationMessage(
    BuildContext context,
    MediaInputValidationError error,
  ) {
    final l10n = AppLocalizations.of(context);
    return switch (error) {
      MediaInputValidationError.invalidTimestamp => l10n.invalidTimestamp,
      MediaInputValidationError.endNotAfterStart => l10n.endMustFollowStart,
      MediaInputValidationError.invalidDuration => l10n.invalidPositiveDuration,
      MediaInputValidationError.invalidPlaylistRange =>
        l10n.invalidPlaylistRange,
    };
  }

  final List<Preset> _videoPresets = [
    Preset.videoCompatibility1080p,
    Preset.videoBestQuality4K,
    Preset.videoCompatibility720p,
    Preset.videoCompact480p,
  ];

  final List<Preset> _audioPresets = [
    Preset.audioMp3,
    Preset.audioM4a,
    Preset.audioOpus,
    Preset.audioBestOriginal,
  ];

  @override
  void dispose() {
    _startTimeController.dispose();
    _endTimeController.dispose();
    _playlistRangeController.dispose();
    super.dispose();
  }

  String? _buildDownloadSectionString() {
    if (!_enableTimeCut) return null;
    final start = _startTimeController.text.trim();
    final end = _endTimeController.text.trim();
    if (start.isEmpty && end.isEmpty) return null;

    final s = start.isEmpty ? '00:00' : start;
    final e = end.isEmpty ? '99:59:59' : end;
    return '*$s-$e';
  }

  String? _buildCustomFormatSelector() {
    if (!_enableCustomFormat) return null;
    if (_selectedVideoFormatId != null && _selectedAudioFormatId != null) {
      return '$_selectedVideoFormatId+$_selectedAudioFormatId';
    } else if (_selectedVideoFormatId != null) {
      return '$_selectedVideoFormatId+bestaudio/best';
    } else if (_selectedAudioFormatId != null) {
      return 'bestvideo+$_selectedAudioFormatId';
    }
    return null;
  }

  String? _buildMatchFilters() {
    if (_excludeLiveStreams) {
      return '!is_live';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isPlaylist = widget.mediaInfo.isPlaylist;
    final currentList = _isVideoTab ? _videoPresets : _audioPresets;
    final audioLanguages = widget.mediaInfo.availableAudioLanguages;

    return Container(
      decoration: BoxDecoration(
        color: AirDownTheme.of(context).cardDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AirDownTheme.of(context).borderMedium,
          width: 1.0,
        ),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Thumbnail + Info + Close Button
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // High-Res Thumbnail with Duration Chip
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 190,
                      height: 108,
                      color: AirDownTheme.of(context).bgSurface,
                      child:
                          widget.mediaInfo.thumbnail != null &&
                              widget.mediaInfo.thumbnail!.isNotEmpty
                          ? Image.network(
                              widget.mediaInfo.thumbnail!,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  Center(
                                    child: Icon(
                                      Icons.movie_outlined,
                                      size: 36,
                                      color: AirDownTheme.of(context).textMuted,
                                    ),
                                  ),
                            )
                          : Center(
                              child: Icon(
                                Icons.movie_outlined,
                                size: 36,
                                color: AirDownTheme.of(context).textMuted,
                              ),
                            ),
                    ),
                  ),
                  if (widget.mediaInfo.durationSeconds != null &&
                      widget.mediaInfo.durationSeconds! > 0)
                    Positioned(
                      bottom: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withAlpha(200),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          widget.mediaInfo.formattedDuration,
                          style: AirDownTheme.monoStyle(
                            context,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 18),

              // Title, Channel, Platform Badge
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.mediaInfo.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AirDownTheme.of(context).textPrimary,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        if (widget.mediaInfo.uploader != null) ...[
                          Icon(
                            Icons.person_outline_rounded,
                            size: 14,
                            color: AirDownTheme.of(context).accentTeal,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              widget.mediaInfo.uploader!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AirDownTheme.of(context).textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AirDownTheme.of(context).bgSurface,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: AirDownTheme.of(context).borderSubtle,
                            ),
                          ),
                          child: Text(
                            (widget.mediaInfo.extractor ?? '').toUpperCase(),
                            style: AirDownTheme.monoStyle(
                              context,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: AirDownTheme.of(context).textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Close Button
              IconButton(
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: AirDownTheme.of(context).textMuted,
                ),
                onPressed: widget.onClose,
              ),
            ],
          ),

          const SizedBox(height: 18),

          // Playlist Notification Bar
          if (isPlaylist) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AirDownTheme.of(context).accentWarning.withAlpha(20),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AirDownTheme.of(context).accentWarning.withAlpha(80),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.playlist_play_rounded,
                    color: AirDownTheme.of(context).accentWarning,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.playlistUrlDescription(
                        widget.mediaInfo.playlistEntries?.length ?? 0,
                      ),
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AirDownTheme.of(context).textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.list_alt_rounded, size: 16),
                    label: Text(l10n.viewList),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AirDownTheme.of(context).accentWarning,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      textStyle: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    onPressed: widget.onOpenPlaylist,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
          ],

          // Type Tab Pill Bar (Video / Audio)
          Row(
            children: [
              _buildTypeTab(
                l10n.combinedVideoAudio,
                Icons.videocam_rounded,
                _isVideoTab,
                () {
                  setState(() {
                    _isVideoTab = true;
                    _selectedPreset = _videoPresets.first;
                  });
                },
              ),
              const SizedBox(width: 10),
              _buildTypeTab(
                l10n.audioOnly,
                Icons.audiotrack_rounded,
                !_isVideoTab,
                () {
                  setState(() {
                    _isVideoTab = false;
                    _selectedPreset = _audioPresets.first;
                  });
                },
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Preset Chips / Cards Grid
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: currentList.map((preset) {
              final isSelected = _selectedPreset.id == preset.id;
              return Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () {
                    setState(() {
                      _selectedPreset = preset;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AirDownTheme.of(context).accentTeal.withAlpha(25)
                          : AirDownTheme.of(context).bgSurface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected
                            ? AirDownTheme.of(context).accentTeal
                            : Colors.transparent,
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.presetLabel(preset),
                          style: TextStyle(
                            fontFamily: 'Plus Jakarta Sans',
                            fontSize: 13,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isSelected
                                ? AirDownTheme.of(context).accentTeal
                                : AirDownTheme.of(context).textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          preset.containerExtension.toUpperCase(),
                          style: AirDownTheme.monoStyle(
                            context,
                            fontSize: 10,
                            color: isSelected
                                ? AirDownTheme.of(context).accentTeal
                                      .withAlpha(180)
                                : AirDownTheme.of(context).textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 18),

          // Collapsible Advanced Options Header
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () =>
                  setState(() => _showAdvancedOptions = !_showAdvancedOptions),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AirDownTheme.of(context).bgSurface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AirDownTheme.of(context).borderSubtle,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _showAdvancedOptions
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.tune_rounded,
                      size: 16,
                      color: AirDownTheme.of(context).accentTeal,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      l10n.advancedOptions,
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AirDownTheme.of(context).accentTeal,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Collapsible Advanced Options Panel Body
          if (_showAdvancedOptions) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AirDownTheme.of(context).bgSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AirDownTheme.of(context).borderSubtle,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Option: Multiaudio Language Selector
                  Row(
                    children: [
                      Semantics(
                        label: l10n.allAudioTracks,
                        toggled: _audioMultiStreams,
                        child: Checkbox(
                          value: _audioMultiStreams,
                          activeColor: AirDownTheme.of(context).accentTeal,
                          checkColor: const Color(0xFF051714),
                          onChanged: (val) =>
                              setState(() => _audioMultiStreams = val ?? false),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: InkWell(
                          onTap: () => setState(
                            () => _audioMultiStreams = !_audioMultiStreams,
                          ),
                          child: Text(
                            l10n.allAudioTracks,
                            style: TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AirDownTheme.of(context).textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Single Audio Language Dropdown (if not multistreams)
                  if (!_audioMultiStreams && audioLanguages.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.only(left: 36, bottom: 8),
                      child: Row(
                        children: [
                          Text(
                            l10n.preferredAudioLanguage,
                            style: TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontSize: 11,
                              color: AirDownTheme.of(context).textSecondary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AirDownTheme.of(context).cardDark,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: AirDownTheme.of(context).borderSubtle,
                                width: 1.5,
                              ),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedAudioLanguage,
                                isDense: true,
                                icon: Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 15,
                                  color: AirDownTheme.of(context).accentTeal,
                                ),
                                dropdownColor: AirDownTheme.of(context)
                                    .cardDarkElevated,
                                borderRadius: BorderRadius.circular(8),
                                style: TextStyle(
                                  fontFamily: 'Plus Jakarta Sans',
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AirDownTheme.of(context).textPrimary,
                                ),
                                items: [
                                  DropdownMenuItem(
                                    value: 'default',
                                    child: Text(
                                      l10n.defaultMain,
                                      style: TextStyle(fontSize: 11),
                                    ),
                                  ),
                                  ...audioLanguages.map(
                                    (l) => DropdownMenuItem(
                                      value: l,
                                      child: Text(
                                        l.toUpperCase(),
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                    ),
                                  ),
                                ],
                                onChanged: (v) {
                                  if (v != null) {
                                    setState(() => _selectedAudioLanguage = v);
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Option 1: Subtitles
                  Row(
                    children: [
                      Semantics(
                        label: l10n.downloadEmbedSubtitles,
                        toggled: _embedSubtitles,
                        child: Checkbox(
                          value: _embedSubtitles,
                          activeColor: AirDownTheme.of(context).accentTeal,
                          checkColor: const Color(0xFF051714),
                          onChanged: (val) =>
                              setState(() => _embedSubtitles = val ?? false),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: InkWell(
                          onTap: () => setState(
                            () => _embedSubtitles = !_embedSubtitles,
                          ),
                          child: Text(
                            l10n.downloadEmbedSubtitles,
                            style: TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontSize: 12,
                              color: AirDownTheme.of(context).textPrimary,
                            ),
                          ),
                        ),
                      ),
                      if (_embedSubtitles) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AirDownTheme.of(context).cardDark,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: AirDownTheme.of(context).borderSubtle,
                              width: 1.5,
                            ),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _selectedSubtitleLang,
                              isDense: true,
                              icon: Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 15,
                                color: AirDownTheme.of(context).accentTeal,
                              ),
                              dropdownColor: AirDownTheme.of(context)
                                  .cardDarkElevated,
                              borderRadius: BorderRadius.circular(8),
                              style: TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AirDownTheme.of(context).textPrimary,
                              ),
                              items: [
                                DropdownMenuItem(
                                  value: 'es,en.*',
                                  child: Text(
                                    l10n.spanishEnglish,
                                    style: TextStyle(fontSize: 11),
                                  ),
                                ),
                                DropdownMenuItem(
                                  value: 'es.*',
                                  child: Text(
                                    l10n.spanishOnly,
                                    style: TextStyle(fontSize: 11),
                                  ),
                                ),
                                DropdownMenuItem(
                                  value: 'en.*',
                                  child: Text(
                                    l10n.englishOnly,
                                    style: TextStyle(fontSize: 11),
                                  ),
                                ),
                                DropdownMenuItem(
                                  value: 'all',
                                  child: Text(
                                    l10n.allLanguages,
                                    style: TextStyle(fontSize: 11),
                                  ),
                                ),
                              ],
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() => _selectedSubtitleLang = v);
                                }
                              },
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),

                  // Subtitles Mode: Soft vs Hard
                  if (_embedSubtitles) ...[
                    Padding(
                      padding: const EdgeInsets.only(left: 36, bottom: 8),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _buildCustomPill(
                            label: l10n.softSubtitles,
                            isSelected: !_burnSubtitles,
                            onTap: () => setState(() => _burnSubtitles = false),
                          ),
                          _buildCustomPill(
                            label: l10n.hardSubtitles,
                            isSelected: _burnSubtitles,
                            onTap: () => setState(() => _burnSubtitles = true),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Option 2: SponsorBlock
                  Row(
                    children: [
                      Semantics(
                        label: l10n.skipSponsors,
                        toggled: _sponsorblockRemove,
                        child: Checkbox(
                          value: _sponsorblockRemove,
                          activeColor: AirDownTheme.of(context).accentTeal,
                          checkColor: const Color(0xFF051714),
                          onChanged: (val) => setState(
                            () => _sponsorblockRemove = val ?? false,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: InkWell(
                          onTap: () => setState(
                            () => _sponsorblockRemove = !_sponsorblockRemove,
                          ),
                          child: Text(
                            l10n.skipSponsors,
                            style: TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontSize: 12,
                              color: AirDownTheme.of(context).textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Option 3: Split Chapters
                  Row(
                    children: [
                      Semantics(
                        label: l10n.splitChapters,
                        toggled: _splitChapters,
                        child: Checkbox(
                          value: _splitChapters,
                          activeColor: AirDownTheme.of(context).accentTeal,
                          checkColor: const Color(0xFF051714),
                          onChanged: (val) =>
                              setState(() => _splitChapters = val ?? false),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: InkWell(
                          onTap: () =>
                              setState(() => _splitChapters = !_splitChapters),
                          child: Text(
                            l10n.splitChapters,
                            style: TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontSize: 12,
                              color: AirDownTheme.of(context).textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Option 4: Time Range Cutting
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Semantics(
                            label: l10n.trimTimeRange,
                            toggled: _enableTimeCut,
                            child: Checkbox(
                              value: _enableTimeCut,
                              activeColor: AirDownTheme.of(context).accentTeal,
                              checkColor: const Color(0xFF051714),
                              onChanged: (val) =>
                                  setState(() => _enableTimeCut = val ?? false),
                            ),
                          ),
                          const SizedBox(width: 4),
                          InkWell(
                            onTap: () => setState(
                              () => _enableTimeCut = !_enableTimeCut,
                            ),
                            child: Text(
                              l10n.trimTimeRange,
                              style: TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontSize: 12,
                                color: AirDownTheme.of(context).textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_enableTimeCut) ...[
                        SizedBox(
                          width: 80,
                          height: 32,
                          child: TextField(
                            controller: _startTimeController,
                            style: AirDownTheme.monoStyle(
                              context,
                              fontSize: 11,
                            ),
                            decoration: InputDecoration(
                              hintText: '00:00',
                              hintStyle: AirDownTheme.monoStyle(
                                context,
                                fontSize: 11,
                                color: AirDownTheme.of(context).textMuted,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                              filled: true,
                              fillColor: AirDownTheme.of(context).cardDark,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ),
                        ),
                        Text(
                          l10n.to,
                          style: TextStyle(
                            color: AirDownTheme.of(context).textMuted,
                            fontSize: 11,
                          ),
                        ),
                        SizedBox(
                          width: 80,
                          height: 32,
                          child: TextField(
                            controller: _endTimeController,
                            style: AirDownTheme.monoStyle(
                              context,
                              fontSize: 11,
                            ),
                            decoration: InputDecoration(
                              hintText: '02:30',
                              hintStyle: AirDownTheme.monoStyle(
                                context,
                                fontSize: 11,
                                color: AirDownTheme.of(context).textMuted,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                              filled: true,
                              fillColor: AirDownTheme.of(context).cardDark,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),

                  // Option: Playlist Filters (if isPlaylist)
                  if (isPlaylist) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.filter_list_rounded,
                              size: 16,
                              color: AirDownTheme.of(context).accentTeal,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              l10n.videoRange,
                              style: TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontSize: 12,
                                color: AirDownTheme.of(context).textPrimary,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(
                          width: 90,
                          height: 32,
                          child: TextField(
                            controller: _playlistRangeController,
                            style: AirDownTheme.monoStyle(
                              context,
                              fontSize: 11,
                            ),
                            decoration: InputDecoration(
                              hintText: '1:20',
                              hintStyle: AirDownTheme.monoStyle(
                                context,
                                fontSize: 11,
                                color: AirDownTheme.of(context).textMuted,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                              filled: true,
                              fillColor: AirDownTheme.of(context).cardDark,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Semantics(
                              label: l10n.excludeLive,
                              toggled: _excludeLiveStreams,
                              child: Checkbox(
                                value: _excludeLiveStreams,
                                activeColor: AirDownTheme.of(context)
                                    .accentTeal,
                                checkColor: const Color(0xFF051714),
                                onChanged: (v) => setState(
                                  () => _excludeLiveStreams = v ?? false,
                                ),
                              ),
                            ),
                            Text(
                              l10n.excludeLive,
                              style: TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontSize: 11,
                                color: AirDownTheme.of(context).textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],

                  // Option 5: Turbo Fragment Concurrency
                  const SizedBox(height: 8),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.flash_on_rounded,
                            size: 16,
                            color: AirDownTheme.of(context).accentTeal,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            l10n.turboAcceleration,
                            style: TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontSize: 12,
                              color: AirDownTheme.of(context).textPrimary,
                            ),
                          ),
                        ],
                      ),
                      ...[1, 2, 4, 8].map((threads) {
                        final isSel = _turboFragments == threads;
                        return _buildCustomPill(
                          label: '${threads}x',
                          isSelected: isSel,
                          onTap: () =>
                              setState(() => _turboFragments = threads),
                        );
                      }),
                    ],
                  ),

                  // Option 6: Custom Format Picker
                  if (widget.mediaInfo.formats.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Semantics(
                          label: l10n.customTracks,
                          toggled: _enableCustomFormat,
                          child: Checkbox(
                            value: _enableCustomFormat,
                            activeColor: AirDownTheme.of(context).accentTeal,
                            checkColor: const Color(0xFF051714),
                            onChanged: (val) => setState(
                              () => _enableCustomFormat = val ?? false,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        InkWell(
                          onTap: () => setState(
                            () => _enableCustomFormat = !_enableCustomFormat,
                          ),
                          child: Text(
                            l10n.customTracks,
                            style: TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontSize: 12,
                              color: AirDownTheme.of(context).textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],

          const SizedBox(height: 20),

          if (_validationError != null) ...[
            Text(
              _validationMessage(context, _validationError!),
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AirDownTheme.of(context).accentError,
              ),
            ),
            const SizedBox(height: 10),
          ],

          // Bottom Action Bar: Download Button
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.download_rounded, size: 18),
              label: Text(
                isPlaylist ? l10n.downloadThisVideo : l10n.downloadNow,
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 12,
                ),
              ),
              onPressed: () {
                final validationError = _validateAdvancedOptions();
                if (validationError != null) {
                  setState(() => _validationError = validationError);
                  return;
                }
                if (_validationError != null) {
                  setState(() => _validationError = null);
                }
                widget.onDownloadSingle(
                  _selectedPreset,
                  embedSubtitles: _embedSubtitles,
                  burnSubtitles: _burnSubtitles,
                  subtitleLanguages: _selectedSubtitleLang,
                  sponsorblockRemove: _sponsorblockRemove,
                  downloadSection: _buildDownloadSectionString(),
                  concurrentFragments: _turboFragments,
                  splitChapters: _splitChapters,
                  customFormatSelector: _buildCustomFormatSelector(),
                  audioMultiStreams: _audioMultiStreams,
                  selectedAudioLanguage: _selectedAudioLanguage,
                  playlistItems: _playlistRangeController.text.trim().isNotEmpty
                      ? _playlistRangeController.text.trim()
                      : null,
                  matchFilters: _buildMatchFilters(),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomPill({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected
                ? AirDownTheme.of(context).accentTeal.withAlpha(25)
                : AirDownTheme.of(context).cardDark,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected
                  ? AirDownTheme.of(context).accentTeal
                  : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected
                  ? AirDownTheme.of(context).accentTeal
                  : AirDownTheme.of(context).textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTypeTab(
    String label,
    IconData icon,
    bool isSelected,
    VoidCallback onTap,
  ) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected
                ? AirDownTheme.of(context).cardDarkElevated
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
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
                size: 15,
                color: isSelected
                    ? AirDownTheme.of(context).accentTeal
                    : AirDownTheme.of(context).textMuted,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? AirDownTheme.of(context).textPrimary
                      : AirDownTheme.of(context).textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
