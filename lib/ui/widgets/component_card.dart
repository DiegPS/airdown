import 'package:flutter/material.dart';

import '../../core/components/component_models.dart';
import '../../l10n/generated/app_localizations.dart';
import '../theme.dart';

class ComponentCard extends StatelessWidget {
  final ComponentInfo component;
  final bool isDownloading;
  final double downloadProgress;
  final VoidCallback onInstallOrUpdate;
  final VoidCallback? onRestorePrevious;

  const ComponentCard({
    super.key,
    required this.component,
    this.isDownloading = false,
    this.downloadProgress = 0.0,
    required this.onInstallOrUpdate,
    this.onRestorePrevious,
  });

  String _formatDisplayVersion(String ver) {
    if (ver.startsWith('v') ||
        ver.startsWith('Nightly') ||
        ver.startsWith('Build') ||
        ver.startsWith('master') ||
        ver.startsWith('autobuild-')) {
      return ver;
    }
    return 'v$ver';
  }

  bool get _isDenoOutdated {
    if (component.type != ComponentType.deno || component.version == null) {
      return false;
    }
    final parts = RegExp(r'^(\d+)\.(\d+)\.(\d+)')
        .firstMatch(component.version!);
    if (parts == null) return false;
    final major = int.parse(parts.group(1)!);
    final minor = int.parse(parts.group(2)!);
    return major < 2 || (major == 2 && minor < 3);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isInstalled = component.isInstalled;
    final isOutdated = _isDenoOutdated || component.updateAvailable;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AirDownTheme.of(context).cardDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isOutdated
              ? AirDownTheme.of(context).accentWarning.withAlpha(120)
              : (isInstalled
                    ? AirDownTheme.of(context).borderMedium
                    : AirDownTheme.of(context).borderSubtle),
          width: 1.5,
        ),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon Container
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isInstalled
                      ? AirDownTheme.of(context).cardDarkElevated
                      : AirDownTheme.of(context).bgSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isInstalled
                        ? AirDownTheme.of(context).borderMedium
                        : AirDownTheme.of(context).borderSubtle,
                  ),
                ),
                child: Icon(
                  isInstalled
                      ? Icons.verified_rounded
                      : Icons.extension_outlined,
                  color: isInstalled
                      ? AirDownTheme.of(context).accentTeal
                      : AirDownTheme.of(context).textMuted,
                  size: 22,
                ),
              ),
              const SizedBox(width: 16),

              // Title, Description, Metadata
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            switch (component.type) {
                              ComponentType.ytDlp => l10n.downloadEngine,
                              ComponentType.ffmpeg => l10n.mediaToolsEngine,
                              ComponentType.deno => l10n.webCompatibilityEngine,
                            },
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AirDownTheme.of(context).textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Status Badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: isOutdated
                                ? AirDownTheme.of(context).accentWarning
                                      .withAlpha(25)
                                : (isInstalled
                                      ? AirDownTheme.of(context).accentSuccess
                                            .withAlpha(15)
                                      : AirDownTheme.of(context).accentWarning
                                            .withAlpha(15)),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: isOutdated
                                  ? AirDownTheme.of(context).accentWarning
                                        .withAlpha(90)
                                  : (isInstalled
                                        ? AirDownTheme.of(context).accentSuccess
                                              .withAlpha(60)
                                        : AirDownTheme.of(context).accentWarning
                                              .withAlpha(60)),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  color: isOutdated
                                      ? AirDownTheme.of(context).accentWarning
                                      : (isInstalled
                                            ? AirDownTheme.of(context)
                                                  .accentSuccess
                                            : AirDownTheme.of(context)
                                                  .accentWarning),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                isInstalled
                                    ? (isOutdated
                                          ? l10n.updateRequired
                                          : l10n.installed)
                                    : l10n.notInstalled,
                                style: TextStyle(
                                  fontFamily: 'Plus Jakarta Sans',
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: isOutdated
                                      ? AirDownTheme.of(context).accentWarning
                                      : (isInstalled
                                            ? AirDownTheme.of(context)
                                                  .accentSuccess
                                            : AirDownTheme.of(context)
                                                  .accentWarning),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      switch (component.type) {
                        ComponentType.ytDlp => l10n.downloadEngineDescription,
                        ComponentType.ffmpeg =>
                          l10n.mediaToolsEngineDescription,
                        ComponentType.deno =>
                          l10n.webCompatibilityEngineDescription,
                      },
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 12,
                        color: AirDownTheme.of(context).textSecondary,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 14,
                      runSpacing: 6,
                      children: [
                        if (isInstalled && component.version != null)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.tag_rounded,
                                size: 13,
                                color: AirDownTheme.of(context).accentTeal,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                l10n.versionLabel(
                                  _formatDisplayVersion(component.version!),
                                ),
                                style: AirDownTheme.monoStyle(
                                  context,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: isOutdated
                                      ? AirDownTheme.of(context).accentWarning
                                      : AirDownTheme.of(context).accentTeal,
                                ),
                              ),
                            ],
                          ),
                        if (component.latestVersion != null)
                          Text(
                            l10n.officialVersion(
                              _formatDisplayVersion(component.latestVersion!),
                            ),
                            style: AirDownTheme.monoStyle(
                              context,
                              fontSize: 11,
                              color: component.updateAvailable
                                  ? AirDownTheme.of(context).accentWarning
                                  : AirDownTheme.of(context).textMuted,
                            ),
                          ),
                        if (component.releaseChannel != null)
                          Text(
                            l10n.channelLabel(component.releaseChannel!),
                            style: AirDownTheme.monoStyle(
                              context,
                              fontSize: 11,
                              color: AirDownTheme.of(context).textMuted,
                            ),
                          ),
                        if (component.sourceReleaseTag != null &&
                            component.sourceReleaseTag != component.version)
                          Text(
                            l10n.releaseLabel(component.sourceReleaseTag!),
                            style: AirDownTheme.monoStyle(
                              context,
                              fontSize: 11,
                              color: AirDownTheme.of(context).textMuted,
                            ),
                          ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.storage_rounded,
                              size: 13,
                              color: AirDownTheme.of(context).textMuted,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              l10n.sizeLabel(component.sizeEstimateMb),
                              style: TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontSize: 11,
                                color: AirDownTheme.of(context).textMuted,
                              ),
                            ),
                          ],
                        ),
                        if (component.path != null)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.folder_outlined,
                                size: 13,
                                color: AirDownTheme.of(context).textMuted,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                component.path!,
                                style: AirDownTheme.monoStyle(
                                  context,
                                  fontSize: 10,
                                  color: AirDownTheme.of(context).textMuted,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (isDownloading) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: downloadProgress > 0 ? downloadProgress : null,
                minHeight: 4,
                backgroundColor: AirDownTheme.of(context).bgSurface,
                valueColor: AlwaysStoppedAnimation<Color>(
                  AirDownTheme.of(context).accentTeal,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.downloadingComponent(
                (downloadProgress * 100).toStringAsFixed(0),
              ),
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 11,
                color: AirDownTheme.of(context).accentTeal,
                fontWeight: FontWeight.bold,
              ),
            ),
          ] else ...[
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (isInstalled &&
                    component.rollbackAvailable &&
                    onRestorePrevious != null) ...[
                  OutlinedButton.icon(
                    icon: const Icon(Icons.restore_rounded, size: 15),
                    label: Text(l10n.restorePrevious),
                    onPressed: onRestorePrevious,
                  ),
                  const SizedBox(width: 8),
                ],
                isInstalled
                    ? (isOutdated
                          ? ElevatedButton.icon(
                              icon: const Icon(Icons.upgrade_rounded, size: 15),
                              label: Text(
                                component.latestVersion == null
                                    ? l10n.updateEngine
                                    : l10n.updateToVersion(
                                        _formatDisplayVersion(
                                          component.latestVersion!,
                                        ),
                                      ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AirDownTheme.of(context)
                                    .accentWarning,
                                foregroundColor: Colors.black,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                textStyle: TextStyle(
                                  fontFamily: 'Plus Jakarta Sans',
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              onPressed: onInstallOrUpdate,
                            )
                          : OutlinedButton.icon(
                              icon: const Icon(Icons.refresh_rounded, size: 15),
                              label: Text(l10n.reinstall),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                              ),
                              onPressed: onInstallOrUpdate,
                            ))
                    : ElevatedButton.icon(
                        icon: const Icon(Icons.download_rounded, size: 15),
                        label: Text(l10n.installComponent),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 9,
                          ),
                        ),
                        onPressed: onInstallOrUpdate,
                      ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
