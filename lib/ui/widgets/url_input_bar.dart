import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/diagnostics/app_diagnostics.dart';

import '../../l10n/generated/app_localizations.dart';
import '../theme.dart';

class UrlInputBar extends StatefulWidget {
  final ValueChanged<String> onSubmitted;
  final bool isLoading;
  final VoidCallback? onCancel;

  const UrlInputBar({
    super.key,
    required this.onSubmitted,
    this.isLoading = false,
    this.onCancel,
  });

  @override
  State<UrlInputBar> createState() => _UrlInputBarState();
}

class _UrlInputBarState extends State<UrlInputBar> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      setState(() {
        _isFocused = _focusNode.hasFocus;
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submit([String? customUrl]) {
    final text = (customUrl ?? _controller.text).trim();
    if (text.isNotEmpty) {
      widget.onSubmitted(text);
    }
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null && data!.text!.trim().isNotEmpty) {
      _controller.text = data.text!.trim();
      _submit();
    }
  }

  (bool isCombo, String singleVideoUrl) _extractSingleVideoFromPlaylistUrl(
    String rawUrl,
  ) {
    try {
      final text = rawUrl.trim();
      final uri = Uri.parse(text);
      final host = uri.host.toLowerCase();

      if (host.contains('youtube.com') || host.contains('youtu.be')) {
        // Case 1: youtube.com/watch?v=VIDEO_ID&list=...
        if (uri.queryParameters.containsKey('v') &&
            uri.queryParameters.containsKey('list')) {
          final videoId = uri.queryParameters['v']!;
          final cleanUri = Uri(
            scheme: uri.scheme.isEmpty ? 'https' : uri.scheme,
            host: uri.host,
            path: uri.path,
            queryParameters: {'v': videoId},
          );
          return (true, cleanUri.toString());
        }
        // Case 2: youtu.be/VIDEO_ID?list=...
        if (host.contains('youtu.be') &&
            uri.pathSegments.isNotEmpty &&
            uri.queryParameters.containsKey('list')) {
          final videoId = uri.pathSegments.first;
          final cleanUri = Uri(
            scheme: uri.scheme.isEmpty ? 'https' : uri.scheme,
            host: 'www.youtube.com',
            path: '/watch',
            queryParameters: {'v': videoId},
          );
          return (true, cleanUri.toString());
        }
      }
    } catch (_) {
      // A parse error can contain a private URL: record only the event.
      AppDiagnostics.record('input.single_video_url_parse_failed');
    }
    return (false, rawUrl);
  }

  (IconData, Color, String) _detectPlatform(String url) {
    final lower = url.toLowerCase();
    if (lower.contains('youtube.com') || lower.contains('youtu.be')) {
      return (
        Icons.play_circle_fill_rounded,
        const Color(0xFFFF3333),
        'YouTube',
      );
    } else if (lower.contains('tiktok.com')) {
      return (Icons.music_note_rounded, const Color(0xFF00E5FF), 'TikTok');
    } else if (lower.contains('instagram.com')) {
      return (Icons.camera_alt_rounded, const Color(0xFFE1306C), 'Instagram');
    } else if (lower.contains('twitter.com') || lower.contains('x.com')) {
      return (
        Icons.flutter_dash_rounded,
        const Color(0xFF1DA1F2),
        'X / Twitter',
      );
    } else if (lower.contains('soundcloud.com')) {
      return (Icons.graphic_eq_rounded, const Color(0xFFFF6600), 'SoundCloud');
    } else if (lower.contains('vimeo.com')) {
      return (Icons.video_collection_rounded, const Color(0xFF1AB7EA), 'Vimeo');
    } else if (lower.contains('twitch.tv')) {
      return (Icons.videogame_asset_rounded, const Color(0xFFA970FF), 'Twitch');
    } else if (lower.contains('reddit.com')) {
      return (Icons.reddit_rounded, const Color(0xFFFF4500), 'Reddit');
    } else if (lower.contains('facebook.com') || lower.contains('fb.watch')) {
      return (Icons.facebook_rounded, const Color(0xFF1877F2), 'Facebook');
    }
    return (
      Icons.link_rounded,
      AirDownTheme.of(context).accentTeal,
      AppLocalizations.of(context).webLink,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final rawText = _controller.text;
    final (platformIcon, platformColor, platformName) = _detectPlatform(
      rawText,
    );
    final hasUrl = rawText.trim().isNotEmpty;
    final (isComboPlaylist, singleVideoUrl) =
        _extractSingleVideoFromPlaylistUrl(rawText);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Main Input Bar Container
        AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            color: AirDownTheme.of(context).bgSurface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _isFocused
                  ? AirDownTheme.of(context).accentTeal
                  : (hasUrl
                        ? AirDownTheme.of(context).borderHighlight
                        : AirDownTheme.of(context).borderSubtle),
              width: 1.5,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: [
              // Dynamic Platform Indicator or Paste Button
              if (hasUrl)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    color: platformColor.withAlpha(20),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: platformColor.withAlpha(60)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(platformIcon, size: 15, color: platformColor),
                      const SizedBox(width: 6),
                      Text(
                        platformName,
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: platformColor,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Tooltip(
                  message: l10n.pasteClipboard,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: widget.isLoading ? null : _pasteFromClipboard,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: AirDownTheme.of(context).cardDark,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AirDownTheme.of(context).borderSubtle,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.content_paste_rounded,
                              size: 15,
                              color: AirDownTheme.of(context).accentTeal,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              l10n.paste,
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
                ),

              const SizedBox(width: 8),

              // Main Text Input
              Expanded(
                child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  enabled: !widget.isLoading,
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    color: AirDownTheme.of(context).textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: InputDecoration(
                    hintText: l10n.urlHint,
                    hintStyle: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 13,
                      color: AirDownTheme.of(context).textMuted,
                    ),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 10,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                  ),
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _submit(),
                ),
              ),

              if (_controller.text.isNotEmpty)
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(
                    width: 36,
                    height: 36,
                  ),
                  icon: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: AirDownTheme.of(context).textMuted,
                  ),
                  onPressed: () {
                    setState(() {
                      _controller.clear();
                    });
                  },
                ),

              const SizedBox(width: 8),

              // Search / Action Buttons
              if (widget.isLoading)
                OutlinedButton.icon(
                  icon: SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AirDownTheme.of(context).accentTeal,
                    ),
                  ),
                  label: Text(l10n.cancel),
                  onPressed: widget.onCancel,
                )
              else if (isComboPlaylist) ...[
                // Smart Button 1: Solo este video
                Tooltip(
                  message: l10n.singleVideoTooltip,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.bolt_rounded, size: 17),
                    label: Text(l10n.onlyThisVideo),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AirDownTheme.of(context).accentTeal,
                      foregroundColor: Theme.of(context).colorScheme.onPrimary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      textStyle: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                    onPressed: () {
                      _controller.text = singleVideoUrl;
                      _submit(singleVideoUrl);
                    },
                  ),
                ),
                const SizedBox(width: 6),
                // Smart Button 2: Playlist completa
                Tooltip(
                  message: l10n.playlistTooltip,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.playlist_play_rounded, size: 17),
                    label: Text(l10n.playlist),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 11,
                      ),
                      textStyle: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                    onPressed: () => _submit(),
                  ),
                ),
              ] else
                ElevatedButton.icon(
                  icon: const Icon(Icons.search_rounded, size: 17),
                  label: Text(l10n.inspect),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 11,
                    ),
                  ),
                  onPressed: () => _submit(),
                ),
            ],
          ),
        ),

        // Helper Notification Banner when Video + Playlist URL is Detected
        if (isComboPlaylist) ...[
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 14,
                  color: AirDownTheme.of(context).accentTeal,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.mixedPlaylistDetected,
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 11,
                      color: AirDownTheme.of(context).textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
