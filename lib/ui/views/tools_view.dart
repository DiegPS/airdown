import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_selector/file_selector.dart';
import 'package:path/path.dart' as p;
import 'package:url_launcher/url_launcher.dart';

import '../../core/tools/media_analysis_model.dart';
import '../../core/tools/media_input_validator.dart';
import '../../core/tools/media_tools_service.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../l10n/localization_extensions.dart';
import '../../state/tools_cubit.dart';
import '../../state/component_cubit.dart';
import '../theme.dart';
import '../widgets/capability_banner.dart';
import '../widgets/media_file_inspector.dart';

class ToolsView extends StatefulWidget {
  const ToolsView({super.key});

  @override
  State<ToolsView> createState() => _ToolsViewState();
}

class _ToolsViewState extends State<ToolsView> {
  final TextEditingController _pathController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _isFocused = false;
  bool _isDragging = false;
  String _selectedCategory = 'all';
  String? _pathValidationError;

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
    _pathController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _analyzePath([String? customPath]) {
    final raw = (customPath ?? _pathController.text).trim().replaceAll('"', '');
    if (raw.isEmpty) {
      setState(() {
        _pathValidationError = AppLocalizations.of(context).filePathRequired;
      });
      return;
    }
    if (!File(raw).existsSync()) {
      setState(() {
        _pathValidationError = AppLocalizations.of(context).fileDoesNotExist;
      });
      return;
    }
    if (_pathValidationError != null) {
      setState(() => _pathValidationError = null);
    }
    context.read<ToolsCubit>().selectAndAnalyzeFile(raw);
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null && data!.text!.trim().isNotEmpty) {
      final text = data.text!.trim().replaceAll('"', '');
      _pathController.text = text;
      _analyzePath(text);
    }
  }

  Future<void> _pickFile() async {
    final mediaTypes = XTypeGroup(
      label: AppLocalizations.of(context).multimedia,
      extensions: [
        'mp4',
        'mkv',
        'webm',
        'mov',
        'avi',
        'mp3',
        'm4a',
        'flac',
        'wav',
        'gif',
      ],
    );
    final file = await openFile(acceptedTypeGroups: [mediaTypes]);
    if (file == null || !mounted) return;
    _pathController.text = file.path;
    _analyzePath(file.path);
  }

  Future<void> _openResult(String path, {required bool folder}) async {
    final l10n = AppLocalizations.of(context);
    try {
      final targetExists = folder
          ? await Directory(p.dirname(path)).exists()
          : await File(path).exists();
      final uri = folder
          ? Uri.directory(p.dirname(path))
          : Uri.file(path, windows: true);
      final opened =
          targetExists && await canLaunchUrl(uri) && await launchUrl(uri);
      if (opened || !mounted) return;
    } catch (_) {
      if (!mounted) return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(folder ? l10n.openFolderFailed : l10n.openFileFailed),
      ),
    );
  }

  (String title, String desc, IconData icon) _getToolMetadata(String toolId) {
    final l10n = AppLocalizations.of(context);
    switch (toolId) {
      case 'remux':
      case 'remux_mp4':
        return (
          l10n.instantRemux,
          l10n.instantRemuxDescription,
          Icons.bolt_rounded,
        );
      case 'trim':
        return (
          l10n.trimVideoAudio,
          l10n.trimVideoAudioDescription,
          Icons.content_cut_rounded,
        );
      case 'vertical_916':
        return (
          l10n.verticalConverter,
          l10n.verticalConverterDescription,
          Icons.stay_current_portrait_rounded,
        );
      case 'extract_audio':
        return (
          l10n.extractAudioTrack,
          l10n.extractAudioDescription,
          Icons.music_note_rounded,
        );
      case 'normalize':
      case 'normalize_audio':
        return (
          l10n.normalizeAudio,
          l10n.normalizeAudioDescription,
          Icons.graphic_eq_rounded,
        );
      case 'silence':
      case 'silence_remove':
        return (
          l10n.silenceDetector,
          l10n.silenceDetectorDescription,
          Icons.volume_off_rounded,
        );
      case 'gif':
      case 'create_gif':
        return (
          l10n.createOptimizedGif,
          l10n.createGifDescription,
          Icons.gif_box_rounded,
        );
      case 'verify':
        return (
          l10n.verifyFileIntegrity,
          l10n.verifyFileIntegrityDescription,
          Icons.verified_user_rounded,
        );
      case 'contact_sheet':
        return (
          l10n.contactSheet,
          l10n.contactSheetDescription,
          Icons.grid_view_rounded,
        );
      default:
        return (
          l10n.multimediaTool,
          l10n.multimediaToolDescription,
          Icons.tune_rounded,
        );
    }
  }

  String _operationLabel(
    AppLocalizations l10n,
    MediaOperationType? operation,
  ) => switch (operation) {
    MediaOperationType.remux => l10n.operationRemux,
    MediaOperationType.gif => l10n.operationGif,
    MediaOperationType.normalizeAudio => l10n.operationNormalizeAudio,
    MediaOperationType.extractAudio => l10n.operationExtractAudio,
    MediaOperationType.fastTrim => l10n.operationFastTrim,
    MediaOperationType.exactTrim => l10n.operationExactTrim,
    MediaOperationType.vertical => l10n.operationVertical,
    MediaOperationType.verify => l10n.operationVerify,
    MediaOperationType.contactSheet => l10n.operationContactSheet,
    MediaOperationType.detectSilences => l10n.operationDetectSilences,
    MediaOperationType.removeSilences => l10n.operationRemoveSilences,
    null => l10n.processingWithFfmpeg,
  };

  ({String title, String description, String badge, String action})
  _getRecommendationMetadata(
    MediaRecommendation recommendation,
    MediaFileAnalysis analysis,
  ) {
    final l10n = AppLocalizations.of(context);
    switch (recommendation.actionType) {
      case 'remux_mp4':
        return (
          title: l10n.recommendRemuxTitle,
          description: l10n.recommendRemuxDescription,
          badge: l10n.recommendRemuxBadge,
          action: l10n.recommendRemuxAction,
        );
      case 'extract_audio':
        if (analysis.hasMultipleAudioTracks) {
          return (
            title: l10n.recommendMultipleAudioTitle,
            description: l10n.recommendMultipleAudioDescription(
              analysis.audioTracks.length,
            ),
            badge: l10n.recommendMultipleAudioBadge(
              analysis.audioTracks.length,
            ),
            action: l10n.recommendExtractAudioAction,
          );
        }
        return (
          title: l10n.recommendExtractAudioTitle,
          description: l10n.recommendExtractAudioDescription,
          badge: l10n.recommendExtractAudioBadge,
          action: l10n.recommendExtractAudioAction,
        );
      case 'normalize_audio':
        return (
          title: analysis.isAudioOnly
              ? l10n.recommendNormalizeAudioOnlyTitle
              : l10n.recommendNormalizeTitle,
          description: analysis.isAudioOnly
              ? l10n.recommendNormalizeAudioOnlyDescription
              : l10n.recommendNormalizeDescription,
          badge: l10n.recommendNormalizeBadge,
          action: l10n.recommendNormalizeAction,
        );
      case 'create_gif':
        return (
          title: l10n.recommendGifTitle,
          description: l10n.recommendGifDescription,
          badge: l10n.recommendGifBadge,
          action: l10n.recommendGifAction,
        );
      case 'vertical_916':
        return (
          title: l10n.recommendVerticalTitle,
          description: l10n.recommendVerticalDescription,
          badge: l10n.recommendVerticalBadge,
          action: l10n.recommendVerticalAction,
        );
      case 'trim':
        return (
          title: l10n.recommendTrimTitle,
          description: l10n.recommendTrimDescription,
          badge: l10n.recommendTrimBadge,
          action: l10n.recommendTrimAction,
        );
      default:
        final tool = _getToolMetadata(recommendation.actionType);
        return (
          title: tool.$1,
          description: tool.$2,
          badge: '',
          action: tool.$1,
        );
    }
  }

  void _showToolFilePrompt(BuildContext context, String toolId) {
    final meta = _getToolMetadata(toolId);
    final promptController = TextEditingController();
    final pathError = ValueNotifier<String?>(null);

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          backgroundColor: AirDownTheme.of(context).bgSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: AirDownTheme.of(context).borderMedium),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AirDownTheme.of(context).cardDark,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AirDownTheme.of(context).borderSubtle,
                  ),
                ),
                child: Icon(
                  meta.$3,
                  color: AirDownTheme.of(context).accentTeal,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meta.$1,
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AirDownTheme.of(context).textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppLocalizations.of(context).selectMediaFile,
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 12,
                        color: AirDownTheme.of(context).textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AirDownTheme.of(context).cardDark,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AirDownTheme.of(context).borderSubtle,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        color: AirDownTheme.of(context).accentTeal,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          meta.$2,
                          style: TextStyle(
                            fontFamily: 'Plus Jakarta Sans',
                            fontSize: 12,
                            color: AirDownTheme.of(context).textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  AppLocalizations.of(context).localFilePath,
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AirDownTheme.of(context).textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ValueListenableBuilder<String?>(
                        valueListenable: pathError,
                        builder: (context, error, _) => TextField(
                          controller: promptController,
                          onChanged: (_) => pathError.value = null,
                          style: TextStyle(
                            fontFamily: 'Plus Jakarta Sans',
                            fontSize: 12,
                            color: AirDownTheme.of(context).textPrimary,
                          ),
                          decoration: InputDecoration(
                            hintText: AppLocalizations.of(context)
                                .localFilePathExample,
                            errorText: error,
                            hintStyle: TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontSize: 12,
                              color: AirDownTheme.of(context).textMuted,
                            ),
                            filled: true,
                            fillColor: AirDownTheme.of(context).cardDark,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(
                                color: AirDownTheme.of(context).borderSubtle,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: AppLocalizations.of(context).pasteClipboard,
                      icon: Icon(
                        Icons.content_paste_rounded,
                        color: AirDownTheme.of(context).accentTeal,
                      ),
                      style: IconButton.styleFrom(
                        backgroundColor: AirDownTheme.of(context).cardDark,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(
                            color: AirDownTheme.of(context).borderSubtle,
                          ),
                        ),
                      ),
                      onPressed: () async {
                        final data = await Clipboard.getData(
                          Clipboard.kTextPlain,
                        );
                        if (data?.text != null &&
                            data!.text!.trim().isNotEmpty) {
                          promptController.text = data.text!.trim().replaceAll(
                            '"',
                            '',
                          );
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: Text(
                AppLocalizations.of(context).cancel,
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  color: AirDownTheme.of(context).textSecondary,
                ),
              ),
            ),
            ElevatedButton.icon(
              icon: const Icon(Icons.arrow_forward_rounded, size: 16),
              label: Text(AppLocalizations.of(context).loadAndOpen),
              onPressed: () {
                final path = promptController.text.trim();
                if (path.isEmpty) {
                  pathError.value = AppLocalizations.of(context)
                      .filePathRequired;
                  return;
                }
                if (!File(path).existsSync()) {
                  pathError.value = AppLocalizations.of(context)
                      .fileDoesNotExist;
                  return;
                }
                Navigator.of(dialogCtx).pop();
                _pathController.text = path;
                _analyzePath(path);
              },
            ),
          ],
        );
      },
    ).whenComplete(() {
      promptController.dispose();
      pathError.dispose();
    });
  }

  void _openToolModal(String toolId, MediaFileAnalysis? analysis) {
    if (analysis == null) {
      _showToolFilePrompt(context, toolId);
      return;
    }

    switch (toolId) {
      case 'remux':
      case 'remux_mp4':
        _showRemuxDialog(context, analysis);
        break;
      case 'gif':
      case 'create_gif':
        _showGifDialog(context, analysis);
        break;
      case 'normalize':
      case 'normalize_audio':
        _showNormalizeDialog(context, analysis);
        break;
      case 'extract_audio':
        _showExtractAudioDialog(context, analysis);
        break;
      case 'trim':
        _showTrimDialog(context, analysis);
        break;
      case 'vertical_916':
        _showVertical916Dialog(context, analysis);
        break;
      case 'verify':
        _showVerifyIntegrityDialog(context, analysis);
        break;
      case 'contact_sheet':
        _showContactSheetDialog(context, analysis);
        break;
      case 'silence':
      case 'silence_remove':
        _showSilenceDialog(context, analysis);
        break;
      default:
        _showRemuxDialog(context, analysis);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<ToolsCubit, ToolsState>(
      builder: (context, state) {
        final analysis = state.analysis;
        final hasFile = analysis != null;

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Page Header (AirDown V3 Standard)
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.tools,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Plus Jakarta Sans',
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AirDownTheme.of(context).textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          AppLocalizations.of(context).localProcessingPrivacy,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Plus Jakarta Sans',
                            fontSize: 13,
                            color: AirDownTheme.of(context).textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (hasFile)
                    Padding(
                      padding: const EdgeInsets.only(left: 16),
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.close_rounded, size: 15),
                        label: Text(AppLocalizations.of(context).changeFile),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                        ),
                        onPressed: state.isProcessing || state.isAnalyzing
                            ? null
                            : () {
                                _pathController.clear();
                                context.read<ToolsCubit>().clearSelection();
                              },
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 20),

              // 2. Processing Banner
              if (state.isProcessing)
                Container(
                  margin: const EdgeInsets.only(bottom: 20),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AirDownTheme.of(context).accentTeal.withAlpha(15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AirDownTheme.of(context).accentTeal.withAlpha(60),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              value: state.operationProgress > 0
                                  ? state.operationProgress
                                  : null,
                              strokeWidth: 2.5,
                              color: AirDownTheme.of(context).accentTeal,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _operationLabel(l10n, state.activeOperation),
                                  style: TextStyle(
                                    fontFamily: 'Plus Jakarta Sans',
                                    color: AirDownTheme.of(context).accentTeal,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 4,
                                  children: [
                                    Text(
                                      '${(state.operationProgress * 100).clamp(0, 100).toStringAsFixed(0)}%',
                                      style: AirDownTheme.monoStyle(
                                        context,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: AirDownTheme.of(context)
                                            .textSecondary,
                                      ),
                                    ),
                                    if (state.operationSpeed != null)
                                      Text(
                                        state.operationSpeed!,
                                        style: AirDownTheme.monoStyle(
                                          context,
                                          fontSize: 11,
                                          color: AirDownTheme.of(context)
                                              .textSecondary,
                                        ),
                                      ),
                                    if (state.activeEncoder != null)
                                      Text(
                                        state.activeEncoderUsesGpu
                                            ? 'GPU • ${state.activeEncoder}'
                                            : state.activeEncoder!,
                                        style: AirDownTheme.monoStyle(
                                          context,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: state.activeEncoderUsesGpu
                                              ? AirDownTheme.of(context)
                                                    .accentSuccess
                                              : AirDownTheme.of(context)
                                                    .textSecondary,
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.stop_rounded, size: 15),
                            label: Text(l10n.cancel),
                            onPressed: () => context
                                .read<ToolsCubit>()
                                .cancelActiveOperation(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          minHeight: 5,
                          value: state.operationProgress > 0
                              ? state.operationProgress
                              : null,
                          backgroundColor: AirDownTheme.of(context).bgSurface,
                          color: AirDownTheme.of(context).accentTeal,
                        ),
                      ),
                    ],
                  ),
                ),

              if (!state.isProcessing && state.lastResultPath != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 20),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AirDownTheme.of(context).accentSuccess.withAlpha(14),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AirDownTheme.of(context).accentSuccess
                          .withAlpha(55),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.task_alt_rounded,
                        color: AirDownTheme.of(context).accentSuccess,
                        size: 22,
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.resultReady,
                              style: TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                color: AirDownTheme.of(context).textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              p.basename(state.lastResultPath!),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AirDownTheme.monoStyle(
                                context,
                                fontSize: 11,
                                color: AirDownTheme.of(context).textSecondary,
                              ),
                            ),
                            if (state.activeEncoder != null) ...[
                              const SizedBox(height: 3),
                              Text(
                                state.activeEncoderUsesGpu
                                    ? 'GPU • ${state.activeEncoder}'
                                    : state.activeEncoder!,
                                style: AirDownTheme.monoStyle(
                                  context,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: state.activeEncoderUsesGpu
                                      ? AirDownTheme.of(context).accentSuccess
                                      : AirDownTheme.of(context).textMuted,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      TextButton.icon(
                        icon: const Icon(Icons.play_arrow_rounded, size: 16),
                        label: Text(l10n.openFile),
                        onPressed: () =>
                            _openResult(state.lastResultPath!, folder: false),
                      ),
                      const SizedBox(width: 6),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.folder_open_rounded, size: 16),
                        label: Text(l10n.openFolder),
                        onPressed: () =>
                            _openResult(state.lastResultPath!, folder: true),
                      ),
                    ],
                  ),
                ),

              // 3. Error Banner
              if (state.errorCode != null || state.error != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 20),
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
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l10n.toolFailure(state.errorCode),
                          style: TextStyle(
                            fontFamily: 'Plus Jakarta Sans',
                            color: AirDownTheme.of(context).accentError,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              if (state.missingComponents.isNotEmpty)
                CapabilityBanner(
                  missingComponents: state.missingComponents,
                  isInstalling:
                      context.watch<ComponentCubit>().state.downloadingType !=
                      null,
                  installProgress: context
                      .watch<ComponentCubit>()
                      .state
                      .downloadProgress,
                  onInstallAndContinue: () async {
                    final componentCubit = context.read<ComponentCubit>();
                    final toolsCubit = context.read<ToolsCubit>();
                    var installed = true;
                    for (final component in state.missingComponents) {
                      installed =
                          await componentCubit.installComponent(component) &&
                          installed;
                    }
                    if (installed && mounted) {
                      await toolsCubit.proceedAfterCapabilityInstall();
                    }
                  },
                  onDismiss: context.read<ToolsCubit>().dismissCapabilityPrompt,
                ),

              // 4. Main Body: State 1 (No File) vs State 2 (File Loaded)
              if (!hasFile) ...[
                _buildDropzoneCard(state),
                const SizedBox(height: 24),
                _buildQuickAccessRow(analysis),
                const SizedBox(height: 28),
                Divider(
                  color: AirDownTheme.of(context).borderSubtle,
                  height: 1,
                ),
                const SizedBox(height: 24),
                _buildCatalogSection(analysis),
              ] else ...[
                _buildFileInspectorCard(analysis),
                const SizedBox(height: 20),
                _buildSmartRecommendations(analysis),
                const SizedBox(height: 28),
                Divider(
                  color: AirDownTheme.of(context).borderSubtle,
                  height: 1,
                ),
                const SizedBox(height: 24),
                _buildContextualToolsList(analysis),
              ],
            ],
          ),
        );
      },
    );
  }

  // --- State 1: Dropzone & File Input ---
  Widget _buildDropzoneCard(ToolsState state) {
    final l10n = AppLocalizations.of(context);
    return DropTarget(
      onDragEntered: (_) => setState(() => _isDragging = true),
      onDragExited: (_) => setState(() => _isDragging = false),
      onDragDone: (details) {
        setState(() => _isDragging = false);
        if (details.files.isEmpty) return;
        final path = details.files.first.path;
        _pathController.text = path;
        _analyzePath(path);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: AirDownTheme.of(context).cardDark,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _isDragging
                ? AirDownTheme.of(context).accentTeal
                : AirDownTheme.of(context).borderSubtle,
            width: 2.0,
          ),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AirDownTheme.of(context).cardDarkElevated,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AirDownTheme.of(context).borderMedium,
                ),
              ),
              child: Icon(
                Icons.upload_file_rounded,
                size: 32,
                color: AirDownTheme.of(context).accentTeal,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              l10n.dragMediaFile,
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AirDownTheme.of(context).textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.supportedMediaFormats,
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 12,
                color: AirDownTheme.of(context).textMuted,
              ),
            ),
            const SizedBox(height: 18),

            // File Input Bar
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              decoration: BoxDecoration(
                color: AirDownTheme.of(context).bgSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _isFocused
                      ? AirDownTheme.of(context).accentTeal
                      : AirDownTheme.of(context).borderSubtle,
                  width: 1.5,
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                children: [
                  Tooltip(
                    message: AppLocalizations.of(context).pastePath,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: state.isAnalyzing ? null : _pasteFromClipboard,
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
                                AppLocalizations.of(context).paste,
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
                  Expanded(
                    child: TextField(
                      controller: _pathController,
                      focusNode: _focusNode,
                      enabled: !state.isAnalyzing && !state.isProcessing,
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        color: AirDownTheme.of(context).textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                      decoration: InputDecoration(
                        hintText: l10n.localPathHint,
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
                      onChanged: (_) {
                        if (_pathValidationError != null) {
                          setState(() => _pathValidationError = null);
                        }
                      },
                      onSubmitted: (_) => _analyzePath(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (state.isAnalyzing)
                    OutlinedButton.icon(
                      icon: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AirDownTheme.of(context).accentTeal,
                        ),
                      ),
                      label: Text(l10n.cancelAnalysis),
                      onPressed: () =>
                          context.read<ToolsCubit>().cancelAnalysis(),
                    )
                  else
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        OutlinedButton.icon(
                          icon: const Icon(Icons.folder_open_rounded, size: 17),
                          label: Text(AppLocalizations.of(context).browse),
                          onPressed: _pickFile,
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.analytics_rounded, size: 17),
                          label: Text(l10n.analyzeFile),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 11,
                            ),
                          ),
                          onPressed: () => _analyzePath(),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            if (_pathValidationError != null) ...[
              const SizedBox(height: 8),
              Text(
                _pathValidationError!,
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AirDownTheme.of(context).accentError,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // --- Quick Access Bar ---
  Widget _buildQuickAccessRow(MediaFileAnalysis? analysis) {
    final l10n = AppLocalizations.of(context);
    final quickTools = [
      (
        label: l10n.remux,
        id: 'remux',
        icon: Icons.bolt_rounded,
        tooltip: l10n.instantRemuxDescription,
      ),
      (
        label: l10n.trim,
        id: 'trim',
        icon: Icons.content_cut_rounded,
        tooltip: l10n.trimVideoAudioDescription,
      ),
      (
        label: '9:16 Shorts',
        id: 'vertical_916',
        icon: Icons.stay_current_portrait_rounded,
        tooltip: l10n.verticalConverterDescription,
      ),
      (
        label: l10n.extractAudio,
        id: 'extract_audio',
        icon: Icons.music_note_rounded,
        tooltip: l10n.extractAudioDescription,
      ),
      (
        label: l10n.normalize,
        id: 'normalize',
        icon: Icons.graphic_eq_rounded,
        tooltip: l10n.normalizeAudioDescription,
      ),
      (
        label: l10n.silences,
        id: 'silence',
        icon: Icons.volume_off_rounded,
        tooltip: l10n.silenceDetectorDescription,
      ),
      (
        label: l10n.createGif,
        id: 'gif',
        icon: Icons.gif_box_rounded,
        tooltip: l10n.createGifDescription,
      ),
      (
        label: l10n.verify,
        id: 'verify',
        icon: Icons.verified_user_rounded,
        tooltip: l10n.verifyFileIntegrityDescription,
      ),
      (
        label: l10n.contactSheet,
        id: 'contact_sheet',
        icon: Icons.grid_view_rounded,
        tooltip: l10n.contactSheetDescription,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              l10n.quickAccess,
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AirDownTheme.of(context).textPrimary,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '· ${l10n.clickToolHint}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontSize: 12,
                  color: AirDownTheme.of(context).textMuted,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: quickTools.map((t) {
            return _QuickAccessChip(
              label: t.label,
              tooltip: t.tooltip,
              icon: t.icon,
              onTap: () => _openToolModal(t.id, analysis),
            );
          }).toList(),
        ),
      ],
    );
  }

  // --- Categorized Catalog ---
  Widget _buildCatalogSection(MediaFileAnalysis? analysis) {
    final l10n = AppLocalizations.of(context);
    final categories = [
      (id: 'all', label: l10n.categoryAll),
      (id: 'video', label: l10n.categoryVideo),
      (id: 'audio', label: l10n.categoryAudio),
      (id: 'metadata', label: l10n.categoryMetadata),
    ];

    final tools = [
      (
        category: 'video',
        id: 'remux',
        title: l10n.instantRemux,
        desc: l10n.instantRemuxDescription,
        icon: Icons.bolt_rounded,
      ),
      (
        category: 'video',
        id: 'trim',
        title: l10n.trimVideoAudio,
        desc: l10n.trimVideoAudioDescription,
        icon: Icons.content_cut_rounded,
      ),
      (
        category: 'video',
        id: 'vertical_916',
        title: l10n.verticalConverter,
        desc: l10n.verticalConverterDescription,
        icon: Icons.stay_current_portrait_rounded,
      ),
      (
        category: 'video',
        id: 'gif',
        title: l10n.createOptimizedGif,
        desc: l10n.createGifDescription,
        icon: Icons.gif_box_rounded,
      ),
      (
        category: 'video',
        id: 'contact_sheet',
        title: l10n.contactSheet,
        desc: l10n.contactSheetDescription,
        icon: Icons.grid_view_rounded,
      ),
      (
        category: 'audio',
        id: 'normalize',
        title: l10n.normalizeAudio,
        desc: l10n.normalizeAudioDescription,
        icon: Icons.graphic_eq_rounded,
      ),
      (
        category: 'audio',
        id: 'extract_audio',
        title: l10n.extractAudioTrack,
        desc: l10n.extractAudioDescription,
        icon: Icons.music_note_rounded,
      ),
      (
        category: 'audio',
        id: 'silence',
        title: l10n.silenceDetector,
        desc: l10n.silenceDetectorDescription,
        icon: Icons.volume_off_rounded,
      ),
      (
        category: 'metadata',
        id: 'verify',
        title: l10n.verifyFileIntegrity,
        desc: l10n.verifyFileIntegrityDescription,
        icon: Icons.verified_user_rounded,
      ),
    ];

    final filtered = _selectedCategory == 'all'
        ? tools
        : tools.where((t) => t.category == _selectedCategory).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.availableTools,
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AirDownTheme.of(context).textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: categories.map((cat) {
                final isSelected = _selectedCategory == cat.id;
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => setState(() => _selectedCategory = cat.id),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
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
                        cat.label,
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 11,
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: isSelected
                              ? AirDownTheme.of(context).accentTeal
                              : AirDownTheme.of(context).textSecondary,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ...filtered.map((t) {
          return _buildToolTile(
            icon: t.icon,
            title: t.title,
            desc: t.desc,
            onTap: () => _openToolModal(t.id, analysis),
          );
        }),
      ],
    );
  }

  // --- State 2: File Inspector Card ---
  Widget _buildFileInspectorCard(MediaFileAnalysis a) {
    return MediaFileInspector(analysis: a);
  }

  // --- State 2: Smart Recommendations ---
  Widget _buildSmartRecommendations(MediaFileAnalysis a) {
    final l10n = AppLocalizations.of(context);
    final recs = a.recommendations;
    if (recs.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.auto_awesome_rounded,
              color: AirDownTheme.of(context).accentTeal,
              size: 16,
            ),
            const SizedBox(width: 8),
            Text(
              l10n.fileRecommendations,
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AirDownTheme.of(context).textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...recs.map((r) {
          final recommendation = _getRecommendationMetadata(r, a);
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AirDownTheme.of(context).cardDark,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AirDownTheme.of(context).borderMedium),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text(
                            recommendation.title,
                            style: TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AirDownTheme.of(context).textPrimary,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AirDownTheme.of(context).accentTeal
                                  .withAlpha(20),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              recommendation.badge,
                              style: AirDownTheme.monoStyle(
                                context,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: AirDownTheme.of(context).accentTeal,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        recommendation.description,
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 11,
                          color: AirDownTheme.of(context).textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    textStyle: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: () => _openToolModal(r.actionType, a),
                  child: Text(recommendation.action),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  // --- State 2: Contextual Tools List ---
  Widget _buildContextualToolsList(MediaFileAnalysis a) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.availableTools,
          style: TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AirDownTheme.of(context).textPrimary,
          ),
        ),
        const SizedBox(height: 12),

        // Tool: Remux
        _buildToolTile(
          icon: Icons.bolt_rounded,
          title: l10n.instantRemux,
          desc: l10n.instantRemuxDescription,
          onTap: () => _showRemuxDialog(context, a),
        ),

        // Tool: Trim
        _buildToolTile(
          icon: Icons.content_cut_rounded,
          title: l10n.trimVideoAudio,
          desc: l10n.trimVideoAudioDescription,
          onTap: () => _showTrimDialog(context, a),
        ),

        // Tool: 9:16 Vertical
        if (a.isVideo)
          _buildToolTile(
            icon: Icons.stay_current_portrait_rounded,
            title: l10n.verticalConverter,
            desc: l10n.verticalConverterDescription,
            onTap: () => _showVertical916Dialog(context, a),
          ),

        // Tool: GIF
        if (a.isVideo)
          _buildToolTile(
            icon: Icons.gif_box_rounded,
            title: l10n.createOptimizedGif,
            desc: l10n.createGifDescription,
            onTap: () => _showGifDialog(context, a),
          ),

        // Tool: Contact Sheet
        if (a.isVideo)
          _buildToolTile(
            icon: Icons.grid_view_rounded,
            title: l10n.contactSheet,
            desc: l10n.contactSheetDescription,
            onTap: () => _showContactSheetDialog(context, a),
          ),

        // Tool: Normalize Audio
        _buildToolTile(
          icon: Icons.graphic_eq_rounded,
          title: l10n.normalizeAudio,
          desc: l10n.normalizeAudioDescription,
          onTap: () => _showNormalizeDialog(context, a),
        ),

        // Tool: Extract Audio
        if (a.isVideo)
          _buildToolTile(
            icon: Icons.music_note_rounded,
            title: l10n.extractAudioTrack,
            desc: l10n.extractAudioDescription,
            onTap: () => _showExtractAudioDialog(context, a),
          ),

        // Tool: Verify Integrity
        _buildToolTile(
          icon: Icons.verified_user_rounded,
          title: l10n.verifyFileIntegrity,
          desc: l10n.verifyFileIntegrityDescription,
          onTap: () => _showVerifyIntegrityDialog(context, a),
        ),
      ],
    );
  }

  Widget _buildToolTile({
    required IconData icon,
    required String title,
    required String desc,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AirDownTheme.of(context).cardDark,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AirDownTheme.of(context).borderSubtle),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AirDownTheme.of(context).cardDarkElevated,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AirDownTheme.of(context).borderMedium,
                    ),
                  ),
                  child: Icon(
                    icon,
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
                        title,
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AirDownTheme.of(context).textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        desc,
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 11,
                          color: AirDownTheme.of(context).textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: AirDownTheme.of(context).textMuted,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- Focused Action Dialogs ---
  void _showRemuxDialog(BuildContext ctx, MediaFileAnalysis a) {
    String targetExt = 'mp4';
    showDialog(
      context: ctx,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AirDownTheme.of(context).cardDark,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: AirDownTheme.of(context).borderMedium),
              ),
              title: Row(
                children: [
                  Icon(
                    Icons.bolt_rounded,
                    color: AirDownTheme.of(context).accentTeal,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    AppLocalizations.of(context).instantRemux,
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AirDownTheme.of(context).textPrimary,
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(context).remuxDialogDescription,
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 12,
                      color: AirDownTheme.of(context).textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppLocalizations.of(context).targetFormat,
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AirDownTheme.of(context).textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AirDownTheme.of(context).bgSurface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AirDownTheme.of(context).borderSubtle,
                        width: 1.5,
                      ),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: targetExt,
                        isDense: true,
                        isExpanded: true,
                        icon: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 16,
                          color: AirDownTheme.of(context).accentTeal,
                        ),
                        dropdownColor: AirDownTheme.of(context)
                            .cardDarkElevated,
                        borderRadius: BorderRadius.circular(10),
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AirDownTheme.of(context).textPrimary,
                        ),
                        items: [
                          DropdownMenuItem(
                            value: 'mp4',
                            child: Text(
                              '.MP4 (Universal)',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'mkv',
                            child: Text(
                              '.MKV (Matroska)',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'mov',
                            child: Text(
                              '.MOV (QuickTime)',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setDialogState(() => targetExt = v);
                        },
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: Text(AppLocalizations.of(context).cancel),
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.bolt_rounded, size: 16),
                  label: Text(AppLocalizations.of(context).startRemux),
                  onPressed: () {
                    Navigator.of(dialogCtx).pop();
                    ctx.read<ToolsCubit>().executeRemux(
                      targetExtension: targetExt,
                    );
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showTrimDialog(BuildContext ctx, MediaFileAnalysis a) {
    final startCtrl = TextEditingController(text: '00:00:00');
    final endCtrl = TextEditingController(text: a.formattedDuration);
    final validationError = ValueNotifier<String?>(null);
    bool exactReencode = false;

    showDialog(
      context: ctx,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AirDownTheme.of(context).cardDark,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: AirDownTheme.of(context).borderMedium),
              ),
              title: Row(
                children: [
                  Icon(
                    Icons.content_cut_rounded,
                    color: AirDownTheme.of(context).accentTeal,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    AppLocalizations.of(context).trimFile,
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AirDownTheme.of(context).textPrimary,
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(context).trimIntervalDescription,
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 12,
                      color: AirDownTheme.of(context).textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppLocalizations.of(context).startTime,
                              style: TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontSize: 11,
                                color: AirDownTheme.of(context).textSecondary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              height: 38,
                              decoration: BoxDecoration(
                                color: AirDownTheme.of(context).bgSurface,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: AirDownTheme.of(context).borderSubtle,
                                ),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              alignment: Alignment.centerLeft,
                              child: TextField(
                                controller: startCtrl,
                                style: AirDownTheme.monoStyle(
                                  context,
                                  fontSize: 12,
                                  color: AirDownTheme.of(context).textPrimary,
                                ),
                                decoration: const InputDecoration(
                                  border: InputBorder.none,
                                  isDense: true,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppLocalizations.of(context).endTime,
                              style: TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontSize: 11,
                                color: AirDownTheme.of(context).textSecondary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              height: 38,
                              decoration: BoxDecoration(
                                color: AirDownTheme.of(context).bgSurface,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: AirDownTheme.of(context).borderSubtle,
                                ),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              alignment: Alignment.centerLeft,
                              child: TextField(
                                controller: endCtrl,
                                style: AirDownTheme.monoStyle(
                                  context,
                                  fontSize: 12,
                                  color: AirDownTheme.of(context).textPrimary,
                                ),
                                decoration: const InputDecoration(
                                  border: InputBorder.none,
                                  isDense: true,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ValueListenableBuilder<String?>(
                    valueListenable: validationError,
                    builder: (context, error, _) => error == null
                        ? const SizedBox.shrink()
                        : Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              error,
                              style: TextStyle(
                                fontSize: 11,
                                color: AirDownTheme.of(context).accentError,
                              ),
                            ),
                          ),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(
                      AppLocalizations.of(context).preciseMode,
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AirDownTheme.of(context).textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      exactReencode
                          ? AppLocalizations.of(context).highQualityH264
                          : AppLocalizations.of(context).fastMode,
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 10,
                        color: AirDownTheme.of(context).textSecondary,
                      ),
                    ),
                    value: exactReencode,
                    onChanged: (v) =>
                        setDialogState(() => exactReencode = v ?? false),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: Text(AppLocalizations.of(context).cancel),
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.content_cut_rounded, size: 16),
                  label: Text(AppLocalizations.of(context).startTrim),
                  onPressed: () {
                    final error = MediaInputValidator.validateRange(
                      startCtrl.text,
                      endCtrl.text,
                    );
                    if (error != null) {
                      validationError.value =
                          error == MediaInputValidationError.endNotAfterStart
                          ? AppLocalizations.of(context).endMustFollowStart
                          : AppLocalizations.of(context).invalidTimestamp;
                      return;
                    }
                    Navigator.of(dialogCtx).pop();
                    ctx.read<ToolsCubit>().executeTrim(
                      startTime: startCtrl.text,
                      endTime: endCtrl.text,
                      exactReencode: exactReencode,
                    );
                  },
                ),
              ],
            );
          },
        );
      },
    ).whenComplete(() {
      startCtrl.dispose();
      endCtrl.dispose();
      validationError.dispose();
    });
  }

  void _showVertical916Dialog(BuildContext ctx, MediaFileAnalysis a) {
    String mode = 'blur';
    showDialog(
      context: ctx,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AirDownTheme.of(context).cardDark,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: AirDownTheme.of(context).borderMedium),
              ),
              title: Row(
                children: [
                  Icon(
                    Icons.stay_current_portrait_rounded,
                    color: AirDownTheme.of(context).accentTeal,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    AppLocalizations.of(context).verticalConverter,
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AirDownTheme.of(context).textPrimary,
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(context).verticalDialogDescription,
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 12,
                      color: AirDownTheme.of(context).textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppLocalizations.of(context).adaptationStyle,
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AirDownTheme.of(context).textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AirDownTheme.of(context).bgSurface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AirDownTheme.of(context).borderSubtle,
                        width: 1.5,
                      ),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: mode,
                        isDense: true,
                        isExpanded: true,
                        icon: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 16,
                          color: AirDownTheme.of(context).accentTeal,
                        ),
                        dropdownColor: AirDownTheme.of(context)
                            .cardDarkElevated,
                        borderRadius: BorderRadius.circular(10),
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AirDownTheme.of(context).textPrimary,
                        ),
                        items: [
                          DropdownMenuItem(
                            value: 'blur',
                            child: Text(
                              AppLocalizations.of(context).blurBackground,
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'crop',
                            child: Text(
                              AppLocalizations.of(context).centerCrop,
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'pad',
                            child: Text(
                              AppLocalizations.of(context).blackBars,
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setDialogState(() => mode = v);
                        },
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: Text(AppLocalizations.of(context).cancel),
                ),
                ElevatedButton.icon(
                  icon: const Icon(
                    Icons.stay_current_portrait_rounded,
                    size: 16,
                  ),
                  label: Text(AppLocalizations.of(context).convertVertical),
                  onPressed: () {
                    Navigator.of(dialogCtx).pop();
                    ctx.read<ToolsCubit>().executeConvertToVertical(mode: mode);
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showVerifyIntegrityDialog(BuildContext ctx, MediaFileAnalysis a) {
    showDialog(
      context: ctx,
      builder: (dialogCtx) {
        return AlertDialog(
          backgroundColor: AirDownTheme.of(context).cardDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: AirDownTheme.of(context).borderMedium),
          ),
          title: Row(
            children: [
              Icon(
                Icons.verified_user_rounded,
                color: AirDownTheme.of(context).accentTeal,
                size: 22,
              ),
              const SizedBox(width: 10),
              Text(
                AppLocalizations.of(context).verifyIntegrity,
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AirDownTheme.of(context).textPrimary,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppLocalizations.of(context).integrityExplanation,
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontSize: 12,
                  color: AirDownTheme.of(context).textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AirDownTheme.of(context).bgSurface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AirDownTheme.of(context).borderSubtle,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 16,
                      color: AirDownTheme.of(context).accentTeal,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        AppLocalizations.of(context).originalNotModified,
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 11,
                          color: AirDownTheme.of(context).textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: Text(AppLocalizations.of(context).cancel),
            ),
            ElevatedButton.icon(
              icon: const Icon(Icons.verified_user_rounded, size: 16),
              label: Text(AppLocalizations.of(context).scanFile),
              onPressed: () {
                Navigator.of(dialogCtx).pop();
                ctx.read<ToolsCubit>().executeVerifyIntegrity();
              },
            ),
          ],
        );
      },
    );
  }

  void _showContactSheetDialog(BuildContext ctx, MediaFileAnalysis a) {
    int columns = 3;
    int rows = 3;

    showDialog(
      context: ctx,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AirDownTheme.of(context).cardDark,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: AirDownTheme.of(context).borderMedium),
              ),
              title: Row(
                children: [
                  Icon(
                    Icons.grid_view_rounded,
                    color: AirDownTheme.of(context).accentTeal,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    AppLocalizations.of(context).contactSheet,
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AirDownTheme.of(context).textPrimary,
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(context).contactSheetDescription,
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 12,
                      color: AirDownTheme.of(context).textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppLocalizations.of(context).gridLayout,
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AirDownTheme.of(context).textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AirDownTheme.of(context).bgSurface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AirDownTheme.of(context).borderSubtle,
                        width: 1.5,
                      ),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: '${columns}x$rows',
                        isDense: true,
                        isExpanded: true,
                        icon: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 16,
                          color: AirDownTheme.of(context).accentTeal,
                        ),
                        dropdownColor: AirDownTheme.of(context)
                            .cardDarkElevated,
                        borderRadius: BorderRadius.circular(10),
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AirDownTheme.of(context).textPrimary,
                        ),
                        items: [
                          DropdownMenuItem(
                            value: '3x3',
                            child: Text(
                              AppLocalizations.of(context).frameGrid(3, 3, 9),
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                          DropdownMenuItem(
                            value: '4x4',
                            child: Text(
                              AppLocalizations.of(context).frameGrid(4, 4, 16),
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                          DropdownMenuItem(
                            value: '5x5',
                            child: Text(
                              AppLocalizations.of(context).frameGrid(5, 5, 25),
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            final parts = v.split('x');
                            setDialogState(() {
                              columns = int.parse(parts[0]);
                              rows = int.parse(parts[1]);
                            });
                          }
                        },
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: Text(AppLocalizations.of(context).cancel),
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.grid_view_rounded, size: 16),
                  label: Text(AppLocalizations.of(context).generateImage),
                  onPressed: () {
                    Navigator.of(dialogCtx).pop();
                    ctx.read<ToolsCubit>().executeGenerateContactSheet(
                      columns: columns,
                      rows: rows,
                    );
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showGifDialog(BuildContext ctx, MediaFileAnalysis a) {
    final startCtrl = TextEditingController(text: '00:00:00');
    final durationCtrl = TextEditingController(text: '5');
    final validationError = ValueNotifier<String?>(null);

    showDialog(
      context: ctx,
      builder: (dialogCtx) {
        return AlertDialog(
          backgroundColor: AirDownTheme.of(context).cardDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: AirDownTheme.of(context).borderMedium),
          ),
          title: Row(
            children: [
              Icon(
                Icons.gif_box_rounded,
                color: AirDownTheme.of(context).accentTeal,
                size: 22,
              ),
              const SizedBox(width: 10),
              Text(
                AppLocalizations.of(context).createOptimizedGif,
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AirDownTheme.of(context).textPrimary,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppLocalizations.of(context).gifDialogDescription,
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontSize: 12,
                  color: AirDownTheme.of(context).textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppLocalizations.of(context).startTime,
                          style: TextStyle(
                            fontFamily: 'Plus Jakarta Sans',
                            fontSize: 11,
                            color: AirDownTheme.of(context).textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          height: 38,
                          decoration: BoxDecoration(
                            color: AirDownTheme.of(context).bgSurface,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: AirDownTheme.of(context).borderSubtle,
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          alignment: Alignment.centerLeft,
                          child: TextField(
                            controller: startCtrl,
                            style: AirDownTheme.monoStyle(
                              context,
                              fontSize: 12,
                              color: AirDownTheme.of(context).textPrimary,
                            ),
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppLocalizations.of(context).durationSeconds,
                          style: TextStyle(
                            fontFamily: 'Plus Jakarta Sans',
                            fontSize: 11,
                            color: AirDownTheme.of(context).textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          height: 38,
                          decoration: BoxDecoration(
                            color: AirDownTheme.of(context).bgSurface,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: AirDownTheme.of(context).borderSubtle,
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          alignment: Alignment.centerLeft,
                          child: TextField(
                            controller: durationCtrl,
                            style: AirDownTheme.monoStyle(
                              context,
                              fontSize: 12,
                              color: AirDownTheme.of(context).textPrimary,
                            ),
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              ValueListenableBuilder<String?>(
                valueListenable: validationError,
                builder: (context, error, _) => error == null
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          error,
                          style: TextStyle(
                            fontSize: 11,
                            color: AirDownTheme.of(context).accentError,
                          ),
                        ),
                      ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: Text(AppLocalizations.of(context).cancel),
            ),
            ElevatedButton.icon(
              icon: const Icon(Icons.gif_box_rounded, size: 16),
              label: Text(AppLocalizations.of(context).generateGif),
              onPressed: () {
                if (MediaInputValidator.parseTimestamp(startCtrl.text) ==
                    null) {
                  validationError.value = AppLocalizations.of(context)
                      .invalidTimestamp;
                  return;
                }
                if (MediaInputValidator.validateDuration(durationCtrl.text) !=
                    null) {
                  validationError.value = AppLocalizations.of(context)
                      .invalidPositiveDuration;
                  return;
                }
                Navigator.of(dialogCtx).pop();
                ctx.read<ToolsCubit>().executeCreateGif(
                  startTime: startCtrl.text,
                  duration: durationCtrl.text,
                );
              },
            ),
          ],
        );
      },
    ).whenComplete(() {
      startCtrl.dispose();
      durationCtrl.dispose();
      validationError.dispose();
    });
  }

  void _showNormalizeDialog(BuildContext ctx, MediaFileAnalysis a) {
    showDialog(
      context: ctx,
      builder: (dialogCtx) {
        return AlertDialog(
          backgroundColor: AirDownTheme.of(context).cardDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: AirDownTheme.of(context).borderMedium),
          ),
          title: Row(
            children: [
              Icon(
                Icons.graphic_eq_rounded,
                color: AirDownTheme.of(context).accentTeal,
                size: 22,
              ),
              const SizedBox(width: 10),
              Text(
                AppLocalizations.of(context).normalizeAudio,
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AirDownTheme.of(context).textPrimary,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppLocalizations.of(context).normalizeExplanation,
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontSize: 12,
                  color: AirDownTheme.of(context).textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AirDownTheme.of(context).bgSurface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AirDownTheme.of(context).borderSubtle,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 16,
                      color: AirDownTheme.of(context).accentTeal,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        AppLocalizations.of(context).videoStreamPreserved,
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 11,
                          color: AirDownTheme.of(context).textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: Text(AppLocalizations.of(context).cancel),
            ),
            ElevatedButton.icon(
              icon: const Icon(Icons.graphic_eq_rounded, size: 16),
              label: Text(AppLocalizations.of(context).startNormalization),
              onPressed: () {
                Navigator.of(dialogCtx).pop();
                ctx.read<ToolsCubit>().executeNormalizeAudio();
              },
            ),
          ],
        );
      },
    );
  }

  void _showExtractAudioDialog(BuildContext ctx, MediaFileAnalysis a) {
    String format = 'mp3';
    showDialog(
      context: ctx,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AirDownTheme.of(context).cardDark,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: AirDownTheme.of(context).borderMedium),
              ),
              title: Row(
                children: [
                  Icon(
                    Icons.music_note_rounded,
                    color: AirDownTheme.of(context).accentTeal,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    AppLocalizations.of(context).extractAudioTrack,
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AirDownTheme.of(context).textPrimary,
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(context).extractAudioDescription,
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 12,
                      color: AirDownTheme.of(context).textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppLocalizations.of(context).audioFormat,
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AirDownTheme.of(context).textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AirDownTheme.of(context).bgSurface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AirDownTheme.of(context).borderSubtle,
                        width: 1.5,
                      ),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: format,
                        isDense: true,
                        isExpanded: true,
                        icon: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 16,
                          color: AirDownTheme.of(context).accentTeal,
                        ),
                        dropdownColor: AirDownTheme.of(context)
                            .cardDarkElevated,
                        borderRadius: BorderRadius.circular(10),
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AirDownTheme.of(context).textPrimary,
                        ),
                        items: [
                          DropdownMenuItem(
                            value: 'mp3',
                            child: Text(
                              'MP3 (320 kbps)',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'm4a',
                            child: Text(
                              'M4A / AAC (256 kbps)',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'copy',
                            child: Text(
                              AppLocalizations.of(context)
                                  .originalWithoutReencoding,
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setDialogState(() => format = v);
                        },
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: Text(AppLocalizations.of(context).cancel),
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.music_note_rounded, size: 16),
                  label: Text(AppLocalizations.of(context).extractAudio),
                  onPressed: () {
                    Navigator.of(dialogCtx).pop();
                    ctx.read<ToolsCubit>().executeExtractAudio(format: format);
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showSilenceDialog(BuildContext ctx, MediaFileAnalysis a) {
    SilenceAnalysisResult? analysisResult;
    bool isAnalyzing = false;

    showDialog(
      context: ctx,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AirDownTheme.of(context).cardDark,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: AirDownTheme.of(context).borderMedium),
              ),
              title: Row(
                children: [
                  Icon(
                    Icons.volume_off_rounded,
                    color: AirDownTheme.of(context).accentTeal,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    AppLocalizations.of(context).silenceDetector,
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AirDownTheme.of(context).textPrimary,
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(context).silenceDialogDescription,
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 12,
                      color: AirDownTheme.of(context).textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (analysisResult == null) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AirDownTheme.of(context).bgSurface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AirDownTheme.of(context).borderSubtle,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppLocalizations.of(context).nonDestructiveAnalysis,
                            style: TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AirDownTheme.of(context).textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            AppLocalizations.of(context)
                                .silenceAnalysisDescription,
                            style: TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontSize: 11,
                              color: AirDownTheme.of(context).textSecondary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Center(
                            child: isAnalyzing
                                ? SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AirDownTheme.of(context)
                                          .accentTeal,
                                    ),
                                  )
                                : ElevatedButton.icon(
                                    icon: const Icon(
                                      Icons.analytics_rounded,
                                      size: 16,
                                    ),
                                    label: Text(
                                      AppLocalizations.of(context).scanSilences,
                                    ),
                                    onPressed: () async {
                                      setDialogState(() => isAnalyzing = true);
                                      final res = await ctx
                                          .read<ToolsCubit>()
                                          .executeDetectSilences();
                                      if (!dialogCtx.mounted) return;
                                      setDialogState(() {
                                        isAnalyzing = false;
                                        analysisResult = res;
                                      });
                                    },
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AirDownTheme.of(context).accentTeal
                            .withAlpha(15),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AirDownTheme.of(context).accentTeal
                              .withAlpha(60),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.check_circle_rounded,
                                color: AirDownTheme.of(context).accentSuccess,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                AppLocalizations.of(context).analysisCompleted,
                                style: TextStyle(
                                  fontFamily: 'Plus Jakarta Sans',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AirDownTheme.of(context).textPrimary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            AppLocalizations.of(
                              context,
                            ).detectedPauses(analysisResult!.intervals.length),
                            style: TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontSize: 12,
                              color: AirDownTheme.of(context).textSecondary,
                            ),
                          ),
                          Text(
                            AppLocalizations.of(context).removableTime(
                              analysisResult!.formattedTotalSilence,
                            ),
                            style: TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AirDownTheme.of(context).accentTeal,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: Text(AppLocalizations.of(context).close),
                ),
                if (analysisResult != null &&
                    analysisResult!.intervals.isNotEmpty)
                  ElevatedButton.icon(
                    icon: const Icon(Icons.cut_rounded, size: 16),
                    label: Text(AppLocalizations.of(context).removeSilences),
                    onPressed: () {
                      Navigator.of(dialogCtx).pop();
                      ctx.read<ToolsCubit>().executeRemoveSilences();
                    },
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

class _QuickAccessChip extends StatefulWidget {
  final String label;
  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  const _QuickAccessChip({
    required this.label,
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  @override
  State<_QuickAccessChip> createState() => _QuickAccessChipState();
}

class _QuickAccessChipState extends State<_QuickAccessChip> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      textStyle: TextStyle(
        fontFamily: 'Plus Jakarta Sans',
        fontSize: 12,
        color: AirDownTheme.of(context).textPrimary,
        fontWeight: FontWeight.w500,
      ),
      decoration: BoxDecoration(
        color: AirDownTheme.of(context).cardDarkElevated,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AirDownTheme.of(context).accentTeal.withAlpha(80),
        ),
        boxShadow: const [
          BoxShadow(color: Colors.black45, blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
      waitDuration: const Duration(milliseconds: 250),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: widget.onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: _isHovered
                    ? AirDownTheme.of(context).cardDarkElevated
                    : AirDownTheme.of(context).cardDark,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _isHovered
                      ? AirDownTheme.of(context).accentTeal
                      : Colors.transparent,
                  width: 1.5,
                ),
                boxShadow: _isHovered
                    ? [
                        BoxShadow(
                          color: AirDownTheme.of(context).accentTeal
                              .withAlpha(25),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    widget.icon,
                    size: 15,
                    color: _isHovered
                        ? AirDownTheme.of(context).accentTeal
                        : AirDownTheme.of(context).accentTeal.withAlpha(200),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    widget.label,
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _isHovered
                          ? AirDownTheme.of(context).textPrimary
                          : AirDownTheme.of(context).textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
