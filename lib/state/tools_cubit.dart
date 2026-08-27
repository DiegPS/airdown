import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path/path.dart' as p;

import '../core/components/component_manager.dart';
import '../core/components/component_models.dart';
import '../core/diagnostics/app_diagnostics.dart';
import '../core/tools/media_analysis_model.dart';
import '../core/tools/media_tools_service.dart';

enum MediaOperationType {
  remux,
  gif,
  normalizeAudio,
  extractAudio,
  fastTrim,
  exactTrim,
  vertical,
  verify,
  contactSheet,
  detectSilences,
  removeSilences,
}

class ToolsState extends Equatable {
  final String? selectedFilePath;
  final MediaFileAnalysis? analysis;
  final bool isAnalyzing;
  final bool isProcessing;
  final MediaOperationType? activeOperation;
  final double operationProgress;
  final double processedSeconds;
  final String? operationSpeed;
  final String? activeEncoder;
  final bool activeEncoderUsesGpu;
  final String? lastResultPath;
  final String? error;
  final String? errorCode;
  final List<ComponentType> missingComponents;

  const ToolsState({
    this.selectedFilePath,
    this.analysis,
    this.isAnalyzing = false,
    this.isProcessing = false,
    this.activeOperation,
    this.operationProgress = 0,
    this.processedSeconds = 0,
    this.operationSpeed,
    this.activeEncoder,
    this.activeEncoderUsesGpu = false,
    this.lastResultPath,
    this.error,
    this.errorCode,
    this.missingComponents = const [],
  });

  ToolsState copyWith({
    String? selectedFilePath,
    MediaFileAnalysis? analysis,
    bool? isAnalyzing,
    bool? isProcessing,
    MediaOperationType? activeOperation,
    double? operationProgress,
    double? processedSeconds,
    String? operationSpeed,
    String? activeEncoder,
    bool? activeEncoderUsesGpu,
    String? lastResultPath,
    String? error,
    String? errorCode,
    List<ComponentType>? missingComponents,
    bool clearSelectedFile = false,
    bool clearAnalysis = false,
    bool clearOperation = false,
    bool clearTelemetry = false,
    bool clearResult = false,
    bool clearError = false,
    bool clearMissingComponents = false,
  }) {
    return ToolsState(
      selectedFilePath: clearSelectedFile
          ? null
          : (selectedFilePath ?? this.selectedFilePath),
      analysis: clearAnalysis ? null : (analysis ?? this.analysis),
      isAnalyzing: isAnalyzing ?? this.isAnalyzing,
      isProcessing: isProcessing ?? this.isProcessing,
      activeOperation: clearOperation
          ? null
          : (activeOperation ?? this.activeOperation),
      operationProgress: clearTelemetry
          ? 0
          : (operationProgress ?? this.operationProgress),
      processedSeconds: clearTelemetry
          ? 0
          : (processedSeconds ?? this.processedSeconds),
      operationSpeed: clearTelemetry
          ? null
          : (operationSpeed ?? this.operationSpeed),
      activeEncoder: clearTelemetry
          ? null
          : (activeEncoder ?? this.activeEncoder),
      activeEncoderUsesGpu: clearTelemetry
          ? false
          : (activeEncoderUsesGpu ?? this.activeEncoderUsesGpu),
      lastResultPath: clearResult
          ? null
          : (lastResultPath ?? this.lastResultPath),
      error: clearError ? null : (error ?? this.error),
      errorCode: clearError ? null : (errorCode ?? this.errorCode),
      missingComponents: clearMissingComponents
          ? const []
          : (missingComponents ?? this.missingComponents),
    );
  }

  @override
  List<Object?> get props => [
    selectedFilePath,
    analysis,
    isAnalyzing,
    isProcessing,
    activeOperation,
    operationProgress,
    processedSeconds,
    operationSpeed,
    activeEncoder,
    activeEncoderUsesGpu,
    lastResultPath,
    error,
    errorCode,
    missingComponents,
  ];
}

class ToolsCubit extends Cubit<ToolsState> {
  final MediaToolsService mediaToolsService;
  final ComponentManager? componentManager;
  int _analysisGeneration = 0;

  ToolsCubit({required this.mediaToolsService, this.componentManager})
    : super(const ToolsState());

  bool _beginOperation(MediaOperationType operation) {
    if (state.isProcessing || state.isAnalyzing) {
      return false;
    }
    emit(
      state.copyWith(
        isProcessing: true,
        activeOperation: operation,
        clearError: true,
        clearResult: true,
        clearTelemetry: true,
      ),
    );
    return true;
  }

  void _onProgress(MediaOperationProgress progress) {
    if (isClosed) return;
    emit(
      state.copyWith(
        operationProgress: progress.fraction,
        processedSeconds: progress.processedSeconds,
        operationSpeed: progress.speed,
      ),
    );
  }

  void _onEncoderChanged(String encoder, bool usesGpu) {
    if (isClosed) return;
    emit(state.copyWith(activeEncoder: encoder, activeEncoderUsesGpu: usesGpu));
  }

  void _completeOperation({String? resultPath}) {
    emit(
      state.copyWith(
        isProcessing: false,
        operationProgress: 1,
        lastResultPath: resultPath,
        clearOperation: true,
      ),
    );
  }

  void _failOperation(String label, Object error) {
    final cancelled = error is MediaOperationCancelledException;
    if (!cancelled) {
      AppDiagnostics.record(
        'tools.operation_failed',
        level: AppDiagnosticLevel.error,
        error: error,
        data: {'operation': label},
      );
    }
    emit(
      state.copyWith(
        isProcessing: false,
        errorCode: cancelled ? null : 'processFailed',
        clearError: cancelled,
        clearOperation: true,
        clearTelemetry: true,
      ),
    );
  }

  Future<void> cancelActiveOperation() =>
      mediaToolsService.cancelActiveOperation();

  double? _trimDuration(String start, String end) {
    double? parse(String value) {
      final parts = value.trim().split(':');
      if (parts.isEmpty || parts.length > 3) return null;
      var multiplier = 1.0;
      var total = 0.0;
      for (final part in parts.reversed) {
        final number = double.tryParse(part);
        if (number == null) return null;
        total += number * multiplier;
        multiplier *= 60;
      }
      return total;
    }

    final from = parse(start);
    final to = parse(end);
    if (from == null || to == null || to <= from) return null;
    return to - from;
  }

  Future<String> _nextAvailableOutputPath(String desiredPath) async {
    if (!await File(desiredPath).exists()) return desiredPath;
    final directory = p.dirname(desiredPath);
    final base = p.basenameWithoutExtension(desiredPath);
    final extension = p.extension(desiredPath);
    var suffix = 2;
    while (true) {
      final candidate = p.join(directory, '$base ($suffix)$extension');
      if (!await File(candidate).exists()) return candidate;
      suffix++;
    }
  }

  Future<void> selectAndAnalyzeFile(String filePath) async {
    final generation = ++_analysisGeneration;
    final missing =
        await componentManager?.checkMissingRequirements({
          CapabilityRequirement.mediaTools,
        }) ??
        const <ComponentType>[];
    if (missing.isNotEmpty) {
      emit(
        state.copyWith(
          selectedFilePath: filePath,
          clearAnalysis: true,
          clearError: true,
          missingComponents: missing,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        selectedFilePath: filePath,
        isAnalyzing: true,
        clearAnalysis: true,
        clearError: true,
        clearResult: true,
        clearMissingComponents: true,
      ),
    );

    try {
      final analysis = await mediaToolsService.analyzeFile(filePath);
      if (generation != _analysisGeneration || isClosed) return;
      emit(state.copyWith(analysis: analysis, isAnalyzing: false));
    } catch (e) {
      if (generation != _analysisGeneration || isClosed) return;
      if (e is MediaOperationCancelledException) {
        emit(state.copyWith(isAnalyzing: false, clearError: true));
        return;
      }
      AppDiagnostics.record(
        'tools.analysis_failed',
        level: AppDiagnosticLevel.error,
        error: e,
        data: {'file': p.basename(filePath)},
      );
      emit(state.copyWith(isAnalyzing: false, errorCode: 'analysisFailed'));
    }
  }

  Future<void> cancelAnalysis() async {
    if (!state.isAnalyzing) return;
    _analysisGeneration++;
    await mediaToolsService.cancelActiveOperation();
    if (!isClosed) {
      emit(state.copyWith(isAnalyzing: false, clearError: true));
    }
  }

  Future<void> proceedAfterCapabilityInstall() async {
    final filePath = state.selectedFilePath;
    if (filePath == null) return;
    await selectAndAnalyzeFile(filePath);
  }

  void dismissCapabilityPrompt() {
    emit(state.copyWith(clearMissingComponents: true));
  }

  Future<void> executeRemux({String targetExtension = 'mp4'}) async {
    if (state.selectedFilePath == null) return;
    final inPath = state.selectedFilePath!;
    final dir = p.dirname(inPath);
    final base = p.basenameWithoutExtension(inPath);
    final outPath = await _nextAvailableOutputPath(
      p.join(dir, '${base}_remux.$targetExtension'),
    );

    if (!_beginOperation(MediaOperationType.remux)) return;

    try {
      await mediaToolsService.remuxMedia(
        inputPath: inPath,
        outputPath: outPath,
        durationSeconds: state.analysis?.durationSeconds,
        onProgress: _onProgress,
      );
      _completeOperation(resultPath: outPath);
    } catch (e) {
      _failOperation('Error en Remux', e);
    }
  }

  Future<void> executeCreateGif({
    String? startTime,
    String? duration,
    int fps = 15,
    int width = 480,
  }) async {
    if (state.selectedFilePath == null) return;
    final inPath = state.selectedFilePath!;
    final dir = p.dirname(inPath);
    final base = p.basenameWithoutExtension(inPath);
    final outPath = await _nextAvailableOutputPath(
      p.join(dir, '${base}_clip.gif'),
    );

    if (!_beginOperation(MediaOperationType.gif)) return;

    try {
      await mediaToolsService.createGif(
        inputPath: inPath,
        outputPath: outPath,
        startTime: startTime,
        duration: duration,
        fps: fps,
        width: width,
        sourceDurationSeconds: state.analysis?.durationSeconds,
        onProgress: _onProgress,
      );
      _completeOperation(resultPath: outPath);
    } catch (e) {
      _failOperation('Error al crear GIF', e);
    }
  }

  Future<void> executeNormalizeAudio() async {
    if (state.selectedFilePath == null) return;
    final inPath = state.selectedFilePath!;
    final dir = p.dirname(inPath);
    final ext = p.extension(inPath);
    final base = p.basenameWithoutExtension(inPath);
    final outPath = await _nextAvailableOutputPath(
      p.join(dir, '${base}_normalized$ext'),
    );

    if (!_beginOperation(MediaOperationType.normalizeAudio)) return;

    try {
      await mediaToolsService.normalizeAudio(
        inputPath: inPath,
        outputPath: outPath,
        durationSeconds: state.analysis?.durationSeconds,
        onProgress: _onProgress,
      );
      _completeOperation(resultPath: outPath);
    } catch (e) {
      _failOperation('Error al normalizar audio', e);
    }
  }

  String _originalAudioExtension(String? codec) {
    final normalized = codec?.trim().toLowerCase() ?? '';
    if (normalized.contains('aac') || normalized.contains('alac')) return 'm4a';
    if (normalized.contains('mp3')) return 'mp3';
    if (normalized.contains('opus')) return 'opus';
    if (normalized.contains('vorbis')) return 'ogg';
    if (normalized.contains('flac')) return 'flac';
    if (normalized.startsWith('pcm_') || normalized.contains('wave')) {
      return 'wav';
    }
    // Matroska audio safely accepts the broadest set of source codecs while
    // preserving the original bitstream.
    return 'mka';
  }

  Future<void> executeExtractAudio({String format = 'mp3'}) async {
    if (state.selectedFilePath == null) return;
    final inPath = state.selectedFilePath!;
    final dir = p.dirname(inPath);
    final base = p.basenameWithoutExtension(inPath);
    final outputExtension = format == 'copy'
        ? _originalAudioExtension(state.analysis?.audioCodec)
        : format;
    final outPath = await _nextAvailableOutputPath(
      p.join(dir, '${base}_audio.$outputExtension'),
    );

    if (!_beginOperation(MediaOperationType.extractAudio)) return;

    try {
      await mediaToolsService.extractAudio(
        inputPath: inPath,
        outputPath: outPath,
        format: format,
        durationSeconds: state.analysis?.durationSeconds,
        onProgress: _onProgress,
      );
      _completeOperation(resultPath: outPath);
    } catch (e) {
      _failOperation('Error al extraer audio', e);
    }
  }

  Future<void> executeTrim({
    required String startTime,
    required String endTime,
    bool exactReencode = false,
  }) async {
    if (state.selectedFilePath == null) return;
    final inPath = state.selectedFilePath!;
    final dir = p.dirname(inPath);
    final ext = p.extension(inPath);
    final base = p.basenameWithoutExtension(inPath);
    final outputExtension = exactReencode ? '.mp4' : ext;
    final outPath = await _nextAvailableOutputPath(
      p.join(dir, '${base}_trim$outputExtension'),
    );

    if (!_beginOperation(
      exactReencode
          ? MediaOperationType.exactTrim
          : MediaOperationType.fastTrim,
    )) {
      return;
    }

    try {
      await mediaToolsService.trimMedia(
        inputPath: inPath,
        outputPath: outPath,
        startTime: startTime,
        endTime: endTime,
        exactReencode: exactReencode,
        durationSeconds:
            _trimDuration(startTime, endTime) ??
            state.analysis?.durationSeconds,
        onProgress: _onProgress,
        onEncoderChanged: _onEncoderChanged,
      );
      _completeOperation(resultPath: outPath);
    } catch (e) {
      _failOperation('Error al recortar', e);
    }
  }

  Future<void> executeConvertToVertical({String mode = 'blur'}) async {
    if (state.selectedFilePath == null) return;
    final inPath = state.selectedFilePath!;
    final dir = p.dirname(inPath);
    final base = p.basenameWithoutExtension(inPath);
    final outPath = await _nextAvailableOutputPath(
      p.join(dir, '${base}_9x16.mp4'),
    );

    if (!_beginOperation(MediaOperationType.vertical)) return;

    try {
      await mediaToolsService.convertToVertical916(
        inputPath: inPath,
        outputPath: outPath,
        mode: mode,
        durationSeconds: state.analysis?.durationSeconds,
        onProgress: _onProgress,
        onEncoderChanged: _onEncoderChanged,
      );
      _completeOperation(resultPath: outPath);
    } catch (e) {
      _failOperation('Error al convertir a 9:16', e);
    }
  }

  Future<bool?> executeVerifyIntegrity() async {
    if (state.selectedFilePath == null) return null;
    final inPath = state.selectedFilePath!;

    if (!_beginOperation(MediaOperationType.verify)) return null;

    try {
      final isValid = await mediaToolsService.verifyIntegrity(
        inPath,
        durationSeconds: state.analysis?.durationSeconds,
        onProgress: _onProgress,
      );
      if (isValid) {
        _completeOperation(resultPath: inPath);
      } else {
        _failOperation(
          'Verificación fallida',
          'Se detectaron posibles errores o corrupción en el archivo.',
        );
      }
      return isValid;
    } catch (e) {
      _failOperation('Error al verificar archivo', e);
      return false;
    }
  }

  Future<void> executeGenerateContactSheet({
    int columns = 3,
    int rows = 3,
  }) async {
    if (state.selectedFilePath == null) return;
    final inPath = state.selectedFilePath!;
    final dir = p.dirname(inPath);
    final base = p.basenameWithoutExtension(inPath);
    final outPath = await _nextAvailableOutputPath(
      p.join(dir, '${base}_sheet_${columns}x$rows.jpg'),
    );

    if (!_beginOperation(MediaOperationType.contactSheet)) return;

    try {
      await mediaToolsService.generateContactSheet(
        inputPath: inPath,
        outputPath: outPath,
        columns: columns,
        rows: rows,
        durationSeconds: state.analysis?.durationSeconds,
        onProgress: _onProgress,
      );
      _completeOperation(resultPath: outPath);
    } catch (e) {
      _failOperation('Error al generar miniaturas', e);
    }
  }

  Future<SilenceAnalysisResult?> executeDetectSilences({
    double noiseDb = -30,
    double minDurationSec = 1.5,
  }) async {
    if (state.selectedFilePath == null) return null;
    final inPath = state.selectedFilePath!;

    if (!_beginOperation(MediaOperationType.detectSilences)) return null;

    try {
      final res = await mediaToolsService.detectSilences(
        inputPath: inPath,
        noiseDb: noiseDb,
        minDurationSec: minDurationSec,
        durationSeconds: state.analysis?.durationSeconds,
        onProgress: _onProgress,
      );
      _completeOperation();
      return res;
    } catch (e) {
      _failOperation('Error al detectar silencios', e);
      return null;
    }
  }

  Future<void> executeRemoveSilences({
    double noiseDb = -30,
    double minDurationSec = 1.0,
  }) async {
    if (state.selectedFilePath == null) return;
    final inPath = state.selectedFilePath!;
    final dir = p.dirname(inPath);
    final hasVideo = state.analysis?.isVideo == true;
    final ext = hasVideo ? '.mp4' : p.extension(inPath);
    final base = p.basenameWithoutExtension(inPath);
    final outPath = await _nextAvailableOutputPath(
      p.join(dir, '${base}_no_silence$ext'),
    );

    if (!_beginOperation(MediaOperationType.removeSilences)) return;

    try {
      await mediaToolsService.removeSilences(
        inputPath: inPath,
        outputPath: outPath,
        hasVideo: hasVideo,
        noiseDb: noiseDb,
        minDurationSec: minDurationSec,
        durationSeconds: state.analysis?.durationSeconds,
        onProgress: _onProgress,
        onEncoderChanged: _onEncoderChanged,
      );
      _completeOperation(resultPath: outPath);
    } catch (e) {
      _failOperation('Error al eliminar silencios', e);
    }
  }

  void clearSelection() {
    if (state.isProcessing || state.isAnalyzing) return;
    emit(const ToolsState());
  }

  @override
  Future<void> close() async {
    await mediaToolsService.shutdown();
    return super.close();
  }
}
