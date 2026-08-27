import 'dart:io';

import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import '../../core/diagnostics/app_diagnostics.dart';

import '../../l10n/generated/app_localizations.dart';
import '../theme.dart';

class CustomTitleBar extends StatefulWidget {
  final String title;
  final VoidCallback? onCloseRequested;

  const CustomTitleBar({
    super.key,
    this.title = 'AirDown',
    this.onCloseRequested,
  });

  @override
  State<CustomTitleBar> createState() => _CustomTitleBarState();
}

class _CustomTitleBarState extends State<CustomTitleBar> with WindowListener {
  bool _isMaximized = false;
  bool _isDesktop = false;

  @override
  void initState() {
    super.initState();
    _checkDesktopPlatform();
  }

  void _checkDesktopPlatform() {
    try {
      if (!Platform.environment.containsKey('FLUTTER_TEST') &&
          (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
        _isDesktop = true;
        windowManager.addListener(this);
        _updateMaximizedState();
      }
    } catch (error, stackTrace) {
      AppDiagnostics.record(
        'window.title_bar_initialization_failed',
        error: error,
        stackTrace: stackTrace,
      );
      _isDesktop = false;
    }
  }

  @override
  void dispose() {
    if (_isDesktop) {
      windowManager.removeListener(this);
    }
    super.dispose();
  }

  Future<void> _updateMaximizedState() async {
    if (!_isDesktop) return;
    try {
      final maximized = await windowManager.isMaximized();
      if (mounted) {
        setState(() {
          _isMaximized = maximized;
        });
      }
    } catch (error, stackTrace) {
      AppDiagnostics.record(
        'window.maximized_state_failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  void onWindowMaximize() {
    if (mounted) setState(() => _isMaximized = true);
  }

  @override
  void onWindowUnmaximize() {
    if (mounted) setState(() => _isMaximized = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      height: 38,
      decoration: BoxDecoration(
        color: AirDownTheme.of(context).bgObsidian,
        border: Border(
          bottom: BorderSide(
            color: AirDownTheme.of(context).borderSubtle,
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          // App brand icon & Title
          const SizedBox(width: 14),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AirDownTheme.of(context).accentTeal,
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Icon(
              Icons.cloud_download_rounded,
              color: Colors.white,
              size: 13,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            widget.title,
            style: TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AirDownTheme.of(context).textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          // Central Draggable Area
          Expanded(
            child: _isDesktop
                ? const DragToMoveArea(child: SizedBox(height: double.infinity))
                : const SizedBox(height: double.infinity),
          ),

          // Window Controls (Windows 11 Style)
          if (_isDesktop) ...[
            _TitleBarButton(
              icon: Icons.remove_rounded,
              tooltip: l10n.minimize,
              onPressed: () => windowManager.minimize(),
            ),
            _TitleBarButton(
              icon: _isMaximized
                  ? Icons.filter_none_rounded
                  : Icons.crop_square_rounded,
              iconSize: _isMaximized ? 11 : 13,
              tooltip: _isMaximized ? l10n.restore : l10n.maximize,
              onPressed: () async {
                if (_isMaximized) {
                  await windowManager.unmaximize();
                } else {
                  await windowManager.maximize();
                }
              },
            ),
            _TitleBarButton(
              icon: Icons.close_rounded,
              tooltip: l10n.close,
              isClose: true,
              onPressed: widget.onCloseRequested ?? () => windowManager.close(),
            ),
          ],
        ],
      ),
    );
  }
}

class _TitleBarButton extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool isClose;
  final double iconSize;

  const _TitleBarButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.isClose = false,
    this.iconSize = 13,
  });

  @override
  State<_TitleBarButton> createState() => _TitleBarButtonState();
}

class _TitleBarButtonState extends State<_TitleBarButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    Color bg = Colors.transparent;
    Color iconColor = AirDownTheme.of(context).textSecondary;

    if (_isHovered) {
      if (widget.isClose) {
        bg = const Color(0xFFE81123);
        iconColor = Colors.white;
      } else {
        bg = Colors.white.withAlpha(20);
        iconColor = AirDownTheme.of(context).textPrimary;
      }
    }

    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: Semantics(
          button: true,
          label: widget.tooltip,
          child: SizedBox(
            width: 44,
            height: 38,
            child: InkWell(
              onTap: widget.onPressed,
              focusColor: AirDownTheme.of(context).cardHover,
              hoverColor: Colors.transparent,
              child: ColoredBox(
                color: bg,
                child: Center(
                  child: Icon(
                    widget.icon,
                    size: widget.iconSize,
                    color: iconColor,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
