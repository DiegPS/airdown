import 'package:flutter/material.dart';

import '../../core/components/component_models.dart';
import '../../l10n/generated/app_localizations.dart';
import '../theme.dart';

class CapabilityBanner extends StatelessWidget {
  final List<ComponentType> missingComponents;
  final bool isInstalling;
  final double installProgress;
  final VoidCallback onInstallAndContinue;
  final VoidCallback onDismiss;

  const CapabilityBanner({
    super.key,
    required this.missingComponents,
    this.isInstalling = false,
    this.installProgress = 0.0,
    required this.onInstallAndContinue,
    required this.onDismiss,
  });

  String _getComponentsSummary(AppLocalizations l10n) {
    final names = missingComponents
        .map((c) {
          switch (c) {
            case ComponentType.ytDlp:
              return '${l10n.downloadEngine} (~18 MB)';
            case ComponentType.ffmpeg:
              return '${l10n.mediaToolsEngine} (~85 MB)';
            case ComponentType.deno:
              return '${l10n.webCompatibilityEngine} (~35 MB)';
          }
        })
        .join(', ');
    return names;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1A14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AirDownTheme.of(context).accentWarning.withAlpha(100),
          width: 1.0,
        ),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AirDownTheme.of(context).accentWarning.withAlpha(25),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.extension_rounded,
                  color: AirDownTheme.of(context).accentWarning,
                  size: 20,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.additionalCapabilitiesRequired,
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AirDownTheme.of(context).textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.capabilitiesRequiredDescription(
                        _getComponentsSummary(l10n),
                      ),
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 12,
                        color: AirDownTheme.of(context).textSecondary,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (isInstalling) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: installProgress > 0 ? installProgress : null,
                minHeight: 4,
                backgroundColor: AirDownTheme.of(context).bgSurface,
                valueColor: AlwaysStoppedAnimation<Color>(
                  AirDownTheme.of(context).accentTeal,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.installingCapabilities(
                (installProgress * 100).toStringAsFixed(0),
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
                TextButton(
                  onPressed: onDismiss,
                  child: Text(
                    l10n.cancel,
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      color: AirDownTheme.of(context).textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton.icon(
                  icon: const Icon(
                    Icons.download_for_offline_rounded,
                    size: 16,
                  ),
                  label: Text(l10n.installAndContinue),
                  onPressed: onInstallAndContinue,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AirDownTheme.of(context).accentWarning,
                    foregroundColor: const Color(0xFF051714),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    textStyle: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
