import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:file_selector/file_selector.dart';

import '../../core/components/component_models.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../l10n/localization_extensions.dart';
import '../../state/component_cubit.dart';
import '../../state/settings_cubit.dart';
import '../theme.dart';
import '../widgets/component_card.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SettingsCubit, SettingsState>(
      listenWhen: (previous, current) =>
          previous.persistenceError != current.persistenceError &&
          current.persistenceError != null,
      listener: (context, state) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).settingsSaveError),
          ),
        );
      },
      builder: (context, _) => BlocBuilder<ComponentCubit, ComponentState>(
        builder: (context, componentState) {
          final componentCubit = context.read<ComponentCubit>();
          final settingsCubit = context.watch<SettingsCubit>();
          final settingsState = settingsCubit.state;
          final l10n = AppLocalizations.of(context);

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Text(
                  l10n.settingsTitle,
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AirDownTheme.of(context).textPrimary,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  l10n.settingsDescription,
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 12,
                    color: AirDownTheme.of(context).textSecondary,
                  ),
                ),

                if (componentState.errorCode != null ||
                    componentState.error != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AirDownTheme.of(context).accentError.withAlpha(15),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AirDownTheme.of(context).accentError
                            .withAlpha(70),
                      ),
                    ),
                    child: Text(
                      l10n.componentFailure(componentState.errorCode),
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AirDownTheme.of(context).accentError,
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                Text(
                  l10n.appearanceAndLanguage,
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AirDownTheme.of(context).textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.appearanceAndLanguageDescription,
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 12,
                    color: AirDownTheme.of(context).textMuted,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AirDownTheme.of(context).cardDark,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AirDownTheme.of(context).borderSubtle,
                    ),
                  ),
                  child: Column(
                    children: [
                      _AppearanceSettingRow(
                        icon: Icons.translate_rounded,
                        title: l10n.appLanguage,
                        description: l10n.appearanceLanguageRowDescription,
                        control: _SettingsDropdown<AppLanguage>(
                          value: settingsState.language,
                          items: [
                            DropdownMenuItem(
                              value: AppLanguage.es,
                              child: Text(l10n.spanish, softWrap: false),
                            ),
                            DropdownMenuItem(
                              value: AppLanguage.en,
                              child: Text(l10n.english, softWrap: false),
                            ),
                          ],
                          onChanged: (value) {
                            if (value != null) settingsCubit.setLanguage(value);
                          },
                        ),
                      ),
                      Divider(
                        height: 24,
                        color: AirDownTheme.of(context).borderSubtle,
                      ),
                      _AppearanceSettingRow(
                        icon: Icons.palette_outlined,
                        title: l10n.theme,
                        description: switch (settingsState.themePreference) {
                          AppThemePreference.system =>
                            l10n.themeSystemDescription,
                          AppThemePreference.dark => l10n.themeDarkDescription,
                          AppThemePreference.light =>
                            l10n.themeLightDescription,
                        },
                        control: _SettingsDropdown<AppThemePreference>(
                          value: settingsState.themePreference,
                          items: [
                            DropdownMenuItem(
                              value: AppThemePreference.system,
                              child: Text(l10n.themeSystem, softWrap: false),
                            ),
                            DropdownMenuItem(
                              value: AppThemePreference.dark,
                              child: Text(l10n.themeDark, softWrap: false),
                            ),
                            DropdownMenuItem(
                              value: AppThemePreference.light,
                              child: Text(l10n.themeLight, softWrap: false),
                            ),
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              settingsCubit.setThemePreference(value);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),
                Divider(
                  color: AirDownTheme.of(context).borderSubtle,
                  height: 1,
                ),
                const SizedBox(height: 24),

                // Section: Component Manager ("Modo Nerd")
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.capabilityPackages,
                            style: TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AirDownTheme.of(context).textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.atomicInstallDescription,
                            style: TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontSize: 12,
                              color: AirDownTheme.of(context).textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      icon:
                          componentState.isLoading ||
                              componentState.isCheckingUpdates ||
                              componentState.isDetectingHardware
                          ? SizedBox(
                              width: 13,
                              height: 13,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AirDownTheme.of(context).accentTeal,
                              ),
                            )
                          : const Icon(Icons.sync_rounded, size: 15),
                      label: Text(l10n.checkUpdates),
                      onPressed:
                          componentState.isLoading ||
                              componentState.isCheckingUpdates ||
                              componentState.isDetectingHardware
                          ? null
                          : componentCubit.checkForUpdates,
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Component Cards
                ...ComponentType.values.map((type) {
                  final compInfo = componentState.components[type]!;
                  final isDownloading = componentState.downloadingType == type;

                  return ComponentCard(
                    component: compInfo,
                    isDownloading: isDownloading,
                    downloadProgress: isDownloading
                        ? componentState.downloadProgress
                        : 0.0,
                    onInstallOrUpdate: () {
                      componentCubit.installComponent(type);
                    },
                    onRestorePrevious: compInfo.rollbackAvailable
                        ? () => componentCubit.restorePrevious(type)
                        : null,
                  );
                }),

                // Hardware Acceleration (GPU / Encoders) Probe Card
                if (componentState.hardwareCapabilities != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    decoration: BoxDecoration(
                      color: AirDownTheme.of(context).cardDark,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color:
                            componentState
                                .hardwareCapabilities!
                                .hasGpuAcceleration
                            ? AirDownTheme.of(context).accentTeal.withAlpha(80)
                            : AirDownTheme.of(context).borderSubtle,
                      ),
                    ),
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color:
                                componentState
                                    .hardwareCapabilities!
                                    .hasGpuAcceleration
                                ? AirDownTheme.of(context).accentTeal
                                      .withAlpha(25)
                                : AirDownTheme.of(context).cardDarkElevated,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color:
                                  componentState
                                      .hardwareCapabilities!
                                      .hasGpuAcceleration
                                  ? AirDownTheme.of(context).accentTeal
                                  : AirDownTheme.of(context).borderMedium,
                            ),
                          ),
                          child: Icon(
                            Icons.memory_rounded,
                            color:
                                componentState
                                    .hardwareCapabilities!
                                    .hasGpuAcceleration
                                ? AirDownTheme.of(context).accentTeal
                                : AirDownTheme.of(context).textMuted,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    l10n.hardwareAcceleration,
                                    style: TextStyle(
                                      fontFamily: 'Plus Jakarta Sans',
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: AirDownTheme.of(context)
                                          .textPrimary,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          componentState
                                              .hardwareCapabilities!
                                              .hasGpuAcceleration
                                          ? AirDownTheme.of(context)
                                                .accentSuccess
                                                .withAlpha(30)
                                          : AirDownTheme.of(context).bgSurface,
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(
                                        color:
                                            componentState
                                                .hardwareCapabilities!
                                                .hasGpuAcceleration
                                            ? AirDownTheme.of(context)
                                                  .accentSuccess
                                            : AirDownTheme.of(context)
                                                  .borderSubtle,
                                      ),
                                    ),
                                    child: Text(
                                      componentState
                                          .hardwareCapabilities!
                                          .primaryGpuEngine
                                          .toUpperCase(),
                                      style: AirDownTheme.monoStyle(
                                        context,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color:
                                            componentState
                                                .hardwareCapabilities!
                                                .hasGpuAcceleration
                                            ? AirDownTheme.of(context)
                                                  .accentSuccess
                                            : AirDownTheme.of(context)
                                                  .textMuted,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                componentState
                                        .hardwareCapabilities!
                                        .hasGpuAcceleration
                                    ? '${componentState.hardwareCapabilities!.gpuModelName != null ? '${componentState.hardwareCapabilities!.gpuModelName} • ' : ''}${l10n.activeEncoders([if (componentState.hardwareCapabilities!.nvencH264) 'NVENC H.264', if (componentState.hardwareCapabilities!.nvencHevc) 'NVENC HEVC', if (componentState.hardwareCapabilities!.nvencAv1) 'NVENC AV1', if (componentState.hardwareCapabilities!.qsvH264) 'Intel QSV', if (componentState.hardwareCapabilities!.amfH264) 'AMD AMF'].join(', '))}'
                                    : l10n.gpuCpuFallback,
                                style: TextStyle(
                                  fontFamily: 'Plus Jakarta Sans',
                                  fontSize: 11,
                                  color: AirDownTheme.of(context).textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 24),
                Divider(
                  color: AirDownTheme.of(context).borderSubtle,
                  height: 1,
                ),
                const SizedBox(height: 24),

                // Section: yt-dlp Power Features
                Row(
                  children: [
                    Icon(
                      Icons.bolt_rounded,
                      color: AirDownTheme.of(context).accentTeal,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      l10n.powerTools,
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AirDownTheme.of(context).textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Browser Cookies Card
                Container(
                  decoration: BoxDecoration(
                    color: AirDownTheme.of(context).cardDark,
                    borderRadius: BorderRadius.circular(14),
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
                          Icons.cookie_outlined,
                          color: AirDownTheme.of(context).accentTeal,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.browserSessionTitle,
                              style: TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AirDownTheme.of(context).textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.browserSessionDescription,
                              style: TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontSize: 11,
                                color: AirDownTheme.of(context).textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      SizedBox(
                        width: 210,
                        child: _SettingsDropdown<String>(
                          value: settingsState.browserCookies,
                          items: [
                            DropdownMenuItem(
                              value: 'none',
                              child: Text(l10n.disabled, softWrap: false),
                            ),
                            const DropdownMenuItem(
                              value: 'edge',
                              child: Text('Microsoft Edge', softWrap: false),
                            ),
                            const DropdownMenuItem(
                              value: 'chrome',
                              child: Text('Google Chrome', softWrap: false),
                            ),
                            const DropdownMenuItem(
                              value: 'firefox',
                              child: Text('Mozilla Firefox', softWrap: false),
                            ),
                            const DropdownMenuItem(
                              value: 'brave',
                              child: Text('Brave', softWrap: false),
                            ),
                            const DropdownMenuItem(
                              value: 'opera',
                              child: Text('Opera', softWrap: false),
                            ),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              settingsCubit.setBrowserCookies(val);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Global SponsorBlock and Subtitles Card
                Container(
                  decoration: BoxDecoration(
                    color: AirDownTheme.of(context).cardDark,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AirDownTheme.of(context).borderSubtle,
                    ),
                  ),
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.sponsorBlockTitle,
                                  style: TextStyle(
                                    fontFamily: 'Plus Jakarta Sans',
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: AirDownTheme.of(context).textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  l10n.sponsorBlockDescription,
                                  style: TextStyle(
                                    fontFamily: 'Plus Jakarta Sans',
                                    fontSize: 11,
                                    color: AirDownTheme.of(context).textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Semantics(
                            label: l10n.sponsorBlockTitle,
                            toggled: settingsState.autoSponsorBlock,
                            child: Switch(
                              value: settingsState.autoSponsorBlock,
                              activeThumbColor: AirDownTheme.of(context)
                                  .accentTeal,
                              onChanged: (val) =>
                                  settingsCubit.setAutoSponsorBlock(val),
                            ),
                          ),
                        ],
                      ),
                      Divider(
                        color: AirDownTheme.of(context).borderSubtle,
                        height: 20,
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.embedSubtitlesTitle,
                                  style: TextStyle(
                                    fontFamily: 'Plus Jakarta Sans',
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: AirDownTheme.of(context).textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  l10n.embedSubtitlesDescription,
                                  style: TextStyle(
                                    fontFamily: 'Plus Jakarta Sans',
                                    fontSize: 11,
                                    color: AirDownTheme.of(context).textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Semantics(
                            label: l10n.embedSubtitlesTitle,
                            toggled: settingsState.autoEmbedSubtitles,
                            child: Switch(
                              value: settingsState.autoEmbedSubtitles,
                              activeThumbColor: AirDownTheme.of(context)
                                  .accentTeal,
                              onChanged: (val) =>
                                  settingsCubit.setAutoEmbedSubtitles(val),
                            ),
                          ),
                        ],
                      ),
                      Divider(
                        color: AirDownTheme.of(context).borderSubtle,
                        height: 20,
                      ),
                      // Limitador de velocidad
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.rateLimitTitle,
                                  style: TextStyle(
                                    fontFamily: 'Plus Jakarta Sans',
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: AirDownTheme.of(context).textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  l10n.rateLimitDescription,
                                  style: TextStyle(
                                    fontFamily: 'Plus Jakarta Sans',
                                    fontSize: 11,
                                    color: AirDownTheme.of(context).textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            width: 210,
                            child: _SettingsDropdown<String>(
                              value: settingsState.rateLimit,
                              items: [
                                DropdownMenuItem(
                                  value: 'none',
                                  child: Text(l10n.noLimit, softWrap: false),
                                ),
                                const DropdownMenuItem(
                                  value: '5M',
                                  child: Text('5 MB/s', softWrap: false),
                                ),
                                const DropdownMenuItem(
                                  value: '10M',
                                  child: Text('10 MB/s', softWrap: false),
                                ),
                                const DropdownMenuItem(
                                  value: '25M',
                                  child: Text('25 MB/s', softWrap: false),
                                ),
                              ],
                              onChanged: (v) {
                                if (v != null) {
                                  settingsCubit.setRateLimit(v);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      Divider(
                        color: AirDownTheme.of(context).borderSubtle,
                        height: 20,
                      ),
                      // Evitar descargas duplicadas (--download-archive)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.avoidDuplicateDownloads,
                                  style: TextStyle(
                                    fontFamily: 'Plus Jakarta Sans',
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: AirDownTheme.of(context).textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  l10n.downloadArchiveDescription,
                                  style: TextStyle(
                                    fontFamily: 'Plus Jakarta Sans',
                                    fontSize: 11,
                                    color: AirDownTheme.of(context).textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Semantics(
                            label: l10n.avoidDuplicateDownloads,
                            toggled: settingsState.enableDownloadArchive,
                            child: Switch(
                              value: settingsState.enableDownloadArchive,
                              activeThumbColor: AirDownTheme.of(context)
                                  .accentTeal,
                              onChanged: (val) =>
                                  settingsCubit.setEnableDownloadArchive(val),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),
                Divider(
                  color: AirDownTheme.of(context).borderSubtle,
                  height: 1,
                ),
                const SizedBox(height: 24),

                // Section: General Settings
                Text(
                  l10n.generalDownloadPreferences,
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AirDownTheme.of(context).textPrimary,
                  ),
                ),
                const SizedBox(height: 14),

                // Download Folder Card
                Container(
                  decoration: BoxDecoration(
                    color: AirDownTheme.of(context).cardDark,
                    borderRadius: BorderRadius.circular(14),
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
                          Icons.folder_rounded,
                          color: AirDownTheme.of(context).accentTeal,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.defaultDestinationFolder,
                              style: TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AirDownTheme.of(context).textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              settingsState.downloadDirectory,
                              style: AirDownTheme.monoStyle(
                                context,
                                fontSize: 11,
                                color: AirDownTheme.of(context).textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton(
                        child: Text(l10n.change),
                        onPressed: () async {
                          final selected = await getDirectoryPath();
                          if (selected != null && selected.trim().isNotEmpty) {
                            settingsCubit.setDownloadDirectory(selected);
                          }
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Max Concurrency Slider
                Container(
                  decoration: BoxDecoration(
                    color: AirDownTheme.of(context).cardDark,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AirDownTheme.of(context).borderSubtle,
                    ),
                  ),
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.maxConcurrentDownloads,
                                  style: TextStyle(
                                    fontFamily: 'Plus Jakarta Sans',
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: AirDownTheme.of(context).textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  l10n.maxConcurrentDownloadsDescription,
                                  style: TextStyle(
                                    fontFamily: 'Plus Jakarta Sans',
                                    fontSize: 11,
                                    color: AirDownTheme.of(context).textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AirDownTheme.of(context).accentTeal,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${settingsState.maxConcurrentDownloads}',
                              style: AirDownTheme.monoStyle(
                                context,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: AirDownTheme.of(context).accentTeal,
                          inactiveTrackColor: AirDownTheme.of(context)
                              .cardDarkElevated,
                          activeTickMarkColor: Colors.white,
                          inactiveTickMarkColor: AirDownTheme.of(context)
                              .borderHighlight,
                          thumbColor:
                              Theme.of(context).brightness == Brightness.light
                              ? AirDownTheme.of(context).accentTeal
                              : Colors.white,
                          overlayColor: AirDownTheme.of(context).accentTeal
                              .withAlpha(40),
                        ),
                        child: Slider(
                          value: settingsState.maxConcurrentDownloads
                              .toDouble(),
                          min: 1,
                          max: 6,
                          divisions: 5,
                          onChanged: (val) {
                            settingsCubit.setMaxConcurrentDownloads(
                              val.toInt(),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _AppearanceSettingRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final Widget control;

  const _AppearanceSettingRow({
    required this.icon,
    required this.title,
    required this.description,
    required this.control,
  });

  @override
  Widget build(BuildContext context) {
    final palette = AirDownTheme.of(context);

    final details = Row(
      children: [
        Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: palette.accentTealSubtle,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20, color: palette.accentTeal),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                description,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.fade,
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontSize: 11,
                  color: palette.textMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 620) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              details,
              const SizedBox(height: 12),
              SizedBox(width: double.infinity, child: control),
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: details),
            const SizedBox(width: 24),
            SizedBox(width: 210, child: control),
          ],
        );
      },
    );
  }
}

class _SettingsDropdown<T> extends StatelessWidget {
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  const _SettingsDropdown({
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final palette = AirDownTheme.of(context);

    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: palette.bgSurface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: palette.borderSubtle, width: 1.5),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          items: items,
          onChanged: onChanged,
          isExpanded: true,
          isDense: true,
          borderRadius: BorderRadius.circular(10),
          dropdownColor: palette.cardDarkElevated,
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 16,
            color: palette.accentTeal,
          ),
          style: TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: palette.textPrimary,
          ),
          focusColor: Colors.transparent,
        ),
      ),
    );
  }
}
