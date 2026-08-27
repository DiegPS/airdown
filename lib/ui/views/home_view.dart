import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path/path.dart' as p;

import '../../core/components/component_models.dart';
import '../../core/downloader/preset_engine.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../l10n/localization_extensions.dart';
import '../../state/component_cubit.dart';
import '../../state/download_cubit.dart';
import '../../state/settings_cubit.dart';
import '../theme.dart';
import '../widgets/capability_banner.dart';
import '../widgets/engine_setup_card.dart';
import '../widgets/media_preview_card.dart';
import '../widgets/url_input_bar.dart';
import 'playlist_dialog.dart';

class HomeView extends StatefulWidget {
  final VoidCallback onNavigateToQueue;
  final VoidCallback onNavigateToComponents;

  const HomeView({
    super.key,
    required this.onNavigateToQueue,
    required this.onNavigateToComponents,
  });

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  bool _setupDismissed = false;

  Future<void> _installRecommended(ComponentCubit componentCubit) async {
    for (final type in ComponentType.values) {
      if (componentCubit.state.components[type]?.isInstalled == true) continue;
      final installed = await componentCubit.installComponent(type);
      if (!installed || !mounted) return;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DownloadCubit, DownloadState>(
      builder: (context, downloadState) {
        final downloadCubit = context.read<DownloadCubit>();
        final componentCubit = context.read<ComponentCubit>();
        final settingsState = context.watch<SettingsCubit>().state;
        final componentState = context.watch<ComponentCubit>().state;
        final l10n = AppLocalizations.of(context);

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Hero Section (Clean, modern typography without loud rainbow gradients)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.ultraFastDownloads,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.fade,
                          style: TextStyle(
                            fontFamily: 'Plus Jakarta Sans',
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: AirDownTheme.of(context).textPrimary,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.pasteAnyMediaLink,
                          style: TextStyle(
                            fontFamily: 'Plus Jakarta Sans',
                            fontSize: 13,
                            color: AirDownTheme.of(context).textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (downloadState.activeCount > 0) ...[
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.downloading_rounded, size: 16),
                      label: Text(
                        l10n.downloadsInProgress(downloadState.activeCount),
                      ),
                      onPressed: widget.onNavigateToQueue,
                    ),
                  ],
                ],
              ),

              const SizedBox(height: 22),

              AnimatedSwitcher(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
                reverseDuration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 140),
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SizeTransition(
                    sizeFactor: animation,
                    alignment: Alignment.topCenter,
                    child: child,
                  ),
                ),
                child:
                    !componentState.isLoading &&
                        !_setupDismissed &&
                        ComponentType.values.any(
                          (type) =>
                              componentState.components[type]?.isInstalled !=
                              true,
                        )
                    ? Column(
                        key: const ValueKey('engine-setup'),
                        children: [
                          EngineSetupCard(
                            components: componentState.components,
                            installingType: componentState.downloadingType,
                            installProgress: componentState.downloadProgress,
                            onInstallRecommended:
                                componentState.hasActiveOperation
                                ? null
                                : () => _installRecommended(componentCubit),
                            onChooseComponents: widget.onNavigateToComponents,
                            onDismiss: () {
                              setState(() => _setupDismissed = true);
                            },
                          ),
                          const SizedBox(height: 22),
                        ],
                      )
                    : const SizedBox.shrink(key: ValueKey('engines-ready')),
              ),

              // Search / URL Input
              UrlInputBar(
                isLoading: downloadState.isInspecting,
                onSubmitted: (url) {
                  downloadCubit.inspectUrl(url);
                },
                onCancel: downloadCubit.cancelInspection,
              ),

              // Inspect Error Banner
              if (downloadState.inspectErrorCode != null ||
                  downloadState.inspectError != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AirDownTheme.of(context).accentError.withAlpha(15),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AirDownTheme.of(context).accentError.withAlpha(60),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        color: AirDownTheme.of(context).accentError,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l10n.inspectionFailure(
                            downloadState.inspectErrorCode,
                          ),
                          style: TextStyle(
                            fontFamily: 'Plus Jakarta Sans',
                            color: AirDownTheme.of(context).accentError,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              if (componentState.errorCode != null ||
                  componentState.error != null) ...[
                const SizedBox(height: 16),
                Text(
                  l10n.componentFailure(componentState.errorCode),
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    color: AirDownTheme.of(context).accentError,
                    fontSize: 12,
                  ),
                ),
              ],

              if (downloadState.pendingInspectionPrompt != null) ...[
                const SizedBox(height: 18),
                CapabilityBanner(
                  missingComponents:
                      downloadState.pendingInspectionPrompt!.missingComponents,
                  isInstalling: componentState.downloadingType != null,
                  installProgress: componentState.downloadProgress,
                  onInstallAndContinue: () async {
                    var installed = true;
                    for (final component
                        in downloadState
                            .pendingInspectionPrompt!
                            .missingComponents) {
                      installed =
                          await componentCubit.installComponent(component) &&
                          installed;
                    }
                    if (installed) {
                      await downloadCubit
                          .proceedAfterInspectionCapabilityInstall();
                    }
                  },
                  onDismiss: downloadCubit.dismissInspectionCapabilityPrompt,
                ),
              ],

              // Capability Installation Banner
              if (downloadState.pendingCapabilityPrompt != null) ...[
                const SizedBox(height: 18),
                CapabilityBanner(
                  missingComponents:
                      downloadState.pendingCapabilityPrompt!.missingComponents,
                  isInstalling: componentState.downloadingType != null,
                  installProgress: componentState.downloadProgress,
                  onInstallAndContinue: () async {
                    var installed = true;
                    for (final c
                        in downloadState
                            .pendingCapabilityPrompt!
                            .missingComponents) {
                      installed =
                          await componentCubit.installComponent(c) && installed;
                    }
                    if (!installed ||
                        !await downloadCubit.requirementsAreInstalled(
                          downloadState
                              .pendingCapabilityPrompt!
                              .missingComponents,
                        )) {
                      return;
                    }
                    downloadCubit.proceedAfterCapabilityInstall();
                    widget.onNavigateToQueue();
                  },
                  onDismiss: () {
                    downloadCubit.dismissCapabilityPrompt();
                  },
                ),
              ],

              // Inspected Media Preview Card
              if (downloadState.inspectedMedia != null) ...[
                const SizedBox(height: 22),
                MediaPreviewCard(
                  mediaInfo: downloadState.inspectedMedia!,
                  initialEmbedSubtitles: settingsState.autoEmbedSubtitles,
                  initialSponsorBlock: settingsState.autoSponsorBlock,
                  initialSubtitleLanguages:
                      settingsState.defaultSubtitleLanguage,
                  initialConcurrentFragments: settingsState.turboFragments,
                  onDownloadSingle:
                      (
                        preset, {
                        embedSubtitles = false,
                        burnSubtitles = false,
                        subtitleLanguages,
                        sponsorblockRemove = false,
                        downloadSection,
                        concurrentFragments = 4,
                        splitChapters = false,
                        customFormatSelector,
                        audioMultiStreams = false,
                        selectedAudioLanguage,
                        playlistItems,
                        matchFilters,
                      }) async {
                        final archivePath = settingsState.enableDownloadArchive
                            ? p.join(
                                settingsState.downloadDirectory,
                                '.airdown_archive.txt',
                              )
                            : null;

                        final enqueued = await downloadCubit.requestDownload(
                          mediaInfo: downloadState.inspectedMedia!,
                          preset: preset,
                          outputDir: settingsState.downloadDirectory,
                          embedSubtitles: embedSubtitles,
                          burnSubtitles: burnSubtitles,
                          subtitleLanguages:
                              subtitleLanguages ??
                              settingsState.defaultSubtitleLanguage,
                          sponsorblockRemove: sponsorblockRemove,
                          downloadSection: downloadSection,
                          concurrentFragments: concurrentFragments,
                          browserCookies: settingsState.browserCookies,
                          splitChapters: splitChapters,
                          rateLimit: settingsState.rateLimit,
                          downloadArchive: archivePath,
                          customFormatSelector: customFormatSelector,
                          audioMultiStreams: audioMultiStreams,
                          selectedAudioLanguage: selectedAudioLanguage,
                          playlistItems: playlistItems,
                          matchFilters: matchFilters,
                        );
                        if (enqueued) widget.onNavigateToQueue();
                      },
                  onOpenPlaylist: () {
                    showDialog(
                      context: context,
                      builder: (_) => PlaylistDialog(
                        playlistMedia: downloadState.inspectedMedia!,
                        onStartDownload:
                            (
                              selectedEntries,
                              preset, {
                              concatPlaylist = false,
                            }) async {
                              final archivePath =
                                  settingsState.enableDownloadArchive
                                  ? p.join(
                                      settingsState.downloadDirectory,
                                      '.airdown_archive.txt',
                                    )
                                  : null;

                              final enqueued = await downloadCubit
                                  .requestPlaylistDownload(
                                    mediaInfo: downloadState.inspectedMedia!,
                                    selectedEntries: selectedEntries,
                                    preset: preset,
                                    outputDir: settingsState.downloadDirectory,
                                    embedSubtitles:
                                        settingsState.autoEmbedSubtitles,
                                    subtitleLanguages:
                                        settingsState.defaultSubtitleLanguage,
                                    sponsorblockRemove:
                                        settingsState.autoSponsorBlock,
                                    concurrentFragments:
                                        settingsState.turboFragments,
                                    browserCookies:
                                        settingsState.browserCookies,
                                    rateLimit: settingsState.rateLimit,
                                    downloadArchive: archivePath,
                                    concatPlaylist: concatPlaylist,
                                  );
                              if (enqueued) widget.onNavigateToQueue();
                            },
                      ),
                    );
                  },
                  onClose: () {
                    downloadCubit.clearInspectedMedia();
                  },
                ),
              ],

              const SizedBox(height: 32),

              // Presets & Recipes Header
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.quickRecipes,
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
                  const SizedBox(width: 16),
                  Flexible(
                    child: Text(
                      l10n.optimizedConfigurations,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 12,
                        color: AirDownTheme.of(context).textMuted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Recipes Grid
              Row(
                children: DownloadRecipe.standardRecipes.map((recipe) {
                  return Expanded(
                    child: Tooltip(
                      message: downloadState.inspectedMedia == null
                          ? l10n.recipesRequireInspection
                          : l10n.recipeName(recipe),
                      child: Opacity(
                        opacity: downloadState.inspectedMedia == null ? 0.5 : 1,
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: downloadState.inspectedMedia == null
                                ? null
                                : () async {
                                    final archivePath =
                                        settingsState.enableDownloadArchive
                                        ? p.join(
                                            settingsState.downloadDirectory,
                                            '.airdown_archive.txt',
                                          )
                                        : null;
                                    final enqueued = await downloadCubit
                                        .requestDownload(
                                          mediaInfo:
                                              downloadState.inspectedMedia!,
                                          preset: recipe.preset,
                                          outputDir:
                                              settingsState.downloadDirectory,
                                          embedMetadata: recipe.embedMetadata,
                                          embedThumbnail: recipe.embedThumbnail,
                                          embedSubtitles:
                                              recipe.embedSubtitles ||
                                              settingsState.autoEmbedSubtitles,
                                          subtitleLanguages: settingsState
                                              .defaultSubtitleLanguage,
                                          sponsorblockRemove:
                                              settingsState.autoSponsorBlock,
                                          concurrentFragments:
                                              settingsState.turboFragments,
                                          browserCookies:
                                              settingsState.browserCookies,
                                          rateLimit: settingsState.rateLimit,
                                          downloadArchive: archivePath,
                                        );
                                    if (enqueued) widget.onNavigateToQueue();
                                  },
                            child: Container(
                              margin: const EdgeInsets.only(right: 12),
                              decoration: BoxDecoration(
                                color: AirDownTheme.of(context).cardDark,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AirDownTheme.of(context).borderSubtle,
                                ),
                              ),
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(7),
                                        decoration: BoxDecoration(
                                          color: AirDownTheme.of(context)
                                              .cardDarkElevated,
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: AirDownTheme.of(context)
                                                .borderMedium,
                                          ),
                                        ),
                                        child: Icon(
                                          recipe.preset.type == PresetType.video
                                              ? Icons.videocam_rounded
                                              : Icons.music_note_rounded,
                                          color: AirDownTheme.of(context)
                                              .accentTeal,
                                          size: 16,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          l10n.recipeName(recipe),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontFamily: 'Plus Jakarta Sans',
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                            color: AirDownTheme.of(context)
                                                .textPrimary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AirDownTheme.of(context).bgSurface,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      l10n.presetLabel(recipe.preset),
                                      style: AirDownTheme.monoStyle(
                                        context,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: AirDownTheme.of(context)
                                            .accentTeal,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    children: [
                                      if (recipe.embedMetadata)
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.check_rounded,
                                              size: 12,
                                              color: AirDownTheme.of(context)
                                                  .accentSuccess,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              l10n.metadata,
                                              style: TextStyle(
                                                fontFamily: 'Plus Jakarta Sans',
                                                fontSize: 11,
                                                color: AirDownTheme.of(context)
                                                    .textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      if (recipe.embedThumbnail)
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.check_rounded,
                                              size: 12,
                                              color: AirDownTheme.of(context)
                                                  .accentSuccess,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              l10n.artwork,
                                              style: TextStyle(
                                                fontFamily: 'Plus Jakarta Sans',
                                                fontSize: 11,
                                                color: AirDownTheme.of(context)
                                                    .textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 28),

              // Philosophy Banner (Crisp solid container)
              Container(
                decoration: BoxDecoration(
                  color: AirDownTheme.of(context).cardDark,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AirDownTheme.of(context).borderSubtle,
                  ),
                ),
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AirDownTheme.of(context).cardDarkElevated,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AirDownTheme.of(context).borderMedium,
                        ),
                      ),
                      child: Icon(
                        Icons.verified_user_rounded,
                        color: AirDownTheme.of(context).accentTeal,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.decoupledCapabilities,
                            style: TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: AirDownTheme.of(context).textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.decoupledCapabilitiesDescription,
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
              ),
            ],
          ),
        );
      },
    );
  }
}
