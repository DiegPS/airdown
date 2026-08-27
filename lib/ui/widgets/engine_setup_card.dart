import 'package:flutter/material.dart';

import '../../core/components/component_models.dart';
import '../../l10n/generated/app_localizations.dart';
import '../theme.dart';

class EngineSetupCard extends StatelessWidget {
  final Map<ComponentType, ComponentInfo> components;
  final ComponentType? installingType;
  final double installProgress;
  final VoidCallback? onInstallRecommended;
  final VoidCallback onChooseComponents;
  final VoidCallback onDismiss;

  const EngineSetupCard({
    super.key,
    required this.components,
    required this.installingType,
    required this.installProgress,
    required this.onInstallRecommended,
    required this.onChooseComponents,
    required this.onDismiss,
  });

  String _name(AppLocalizations l10n, ComponentType type) => switch (type) {
    ComponentType.ytDlp => l10n.downloadEngine,
    ComponentType.ffmpeg => l10n.mediaToolsEngine,
    ComponentType.deno => l10n.webCompatibilityEngine,
  };

  String _description(AppLocalizations l10n, ComponentType type) =>
      switch (type) {
        ComponentType.ytDlp => l10n.downloadEngineDescription,
        ComponentType.ffmpeg => l10n.mediaToolsEngineDescription,
        ComponentType.deno => l10n.webCompatibilityEngineDescription,
      };

  IconData _icon(ComponentType type) => switch (type) {
    ComponentType.ytDlp => Icons.download_rounded,
    ComponentType.ffmpeg => Icons.movie_filter_rounded,
    ComponentType.deno => Icons.code_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final palette = AirDownTheme.of(context);
    final isInstalling = installingType != null;

    return Semantics(
      container: true,
      liveRegion: isInstalling,
      child: Container(
        decoration: BoxDecoration(
          color: palette.cardDark,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: palette.borderMedium),
          boxShadow: Theme.of(context).brightness == Brightness.light
              ? [
                  BoxShadow(
                    color: Colors.black.withAlpha(12),
                    blurRadius: 16,
                    offset: const Offset(0, 5),
                  ),
                ]
              : const [],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Stack(
            children: [
              Positioned(
                right: -70,
                top: -90,
                child: ExcludeSemantics(
                  child: Container(
                    width: 260,
                    height: 260,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          palette.accentTeal.withAlpha(28),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final showIllustration = constraints.maxWidth >= 760;
                    final content = _buildContent(context, isInstalling);
                    if (!showIllustration) return content;
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(child: content),
                        const SizedBox(width: 24),
                        ExcludeSemantics(
                          child: Image.asset(
                            'assets/illustrations/engine_setup.png',
                            width: 180,
                            height: 180,
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.medium,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, bool isInstalling) {
    final l10n = AppLocalizations.of(context);
    final palette = AirDownTheme.of(context);
    final progressPercent = (installProgress.clamp(0.0, 1.0) * 100).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.setupAirDownTitle,
            style: TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: palette.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          l10n.setupAirDownDescription,
          style: TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontSize: 12.5,
            height: 1.4,
            color: palette.textSecondary,
          ),
        ),
        const SizedBox(height: 16),
        ...ComponentType.values.map(
          (type) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _EngineSetupRow(
              icon: _icon(type),
              name: _name(l10n, type),
              description: _description(l10n, type),
              isInstalled: components[type]?.isInstalled == true,
              isInstalling: installingType == type,
            ),
          ),
        ),
        if (isInstalling) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.installingComponentProgress(
                    _name(l10n, installingType!),
                    progressPercent,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: palette.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '$progressPercent%',
                style: AirDownTheme.monoStyle(
                  context,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: palette.accentTeal,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: installProgress > 0 ? installProgress : null,
              minHeight: 4,
              backgroundColor: palette.cardDarkElevated,
              color: palette.accentTeal,
              semanticsLabel: l10n.installingRecommendedEngines,
              semanticsValue: installProgress > 0 ? '$progressPercent%' : null,
            ),
          ),
        ],
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ElevatedButton.icon(
              onPressed: onInstallRecommended,
              icon: isInstalling
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.download_for_offline_rounded, size: 18),
              label: Text(
                isInstalling
                    ? l10n.installingRecommendedEngines
                    : l10n.installRecommendedEngines,
              ),
            ),
            OutlinedButton.icon(
              onPressed: isInstalling ? null : onChooseComponents,
              icon: const Icon(Icons.tune_rounded, size: 17),
              label: Text(l10n.chooseComponents),
            ),
            TextButton(
              onPressed: isInstalling ? null : onDismiss,
              child: Text(l10n.notNow),
            ),
          ],
        ),
      ],
    );
  }
}

class _EngineSetupRow extends StatelessWidget {
  final IconData icon;
  final String name;
  final String description;
  final bool isInstalled;
  final bool isInstalling;

  const _EngineSetupRow({
    required this.icon,
    required this.name,
    required this.description,
    required this.isInstalled,
    required this.isInstalling,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = AirDownTheme.of(context);
    final statusColor = isInstalled
        ? palette.accentSuccess
        : isInstalling
        ? palette.accentTeal
        : palette.textMuted;

    return Semantics(
      label: '$name. ${isInstalled ? l10n.installed : l10n.notInstalled}',
      child: ExcludeSemantics(
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: palette.cardDarkElevated,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: Colors.transparent, width: 1.5),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 18, color: palette.accentTeal),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 10.5,
                      color: palette.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 140),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withAlpha(18),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.transparent),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isInstalling)
                    SizedBox(
                      width: 11,
                      height: 11,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.7,
                        color: statusColor,
                      ),
                    )
                  else
                    Icon(
                      isInstalled
                          ? Icons.check_circle_rounded
                          : Icons.circle_outlined,
                      size: 12,
                      color: statusColor,
                    ),
                  const SizedBox(width: 5),
                  Text(
                    isInstalled
                        ? l10n.installed
                        : isInstalling
                        ? l10n.installing
                        : l10n.notInstalled,
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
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
}
