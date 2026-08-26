import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path/path.dart' as p;

import '../core/components/component_manager.dart';
import '../core/components/component_models.dart';
import '../core/tools/media_analysis_model.dart';
import '../core/tools/media_tools_service.dart';

class ToolsState extends Equatable {
  final String? selectedFilePath;
  final MediaFileAnalysis? analysis;
  final bool isAnalyzing;
  final bool isProcessing;
  final String? activeOperation;
  final String? lastResultPath;
  final String? error;
  final List<ComponentType> missingComponents;

  const ToolsState({
    this.selectedFilePath,
    this.analysis,
    this.isAnalyzing = false,
    this.isProcessing = false,
    this.activeOperation,
    this.lastResultPath,
    this.error,
    this.missingComponents = const [],
  });

  ToolsState copyWith({
    String? selectedFilePath,
    MediaFileAnalysis? analysis,
    bool? isAnalyzing,
    bool? isProcessing,
    String? activeOperation,
    String? lastResultPath,
    String? error,
    List<ComponentType>? missingComponents,
    bool clearSelectedFile = false,
    bool clearAnalysis = false,
    bool clearOperation = false,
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
      lastResultPath: clearResult
          ? null
          : (lastResultPath ?? this.lastResultPath),
      error: clearError ? null : (error ?? this.error),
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
    lastResultPath,
    error,
    missingComponents,
  ];
}

class ToolsCubit extends Cubit<ToolsState> {
  final MediaToolsService mediaToolsService;
  final ComponentManager? componentManager;

  ToolsCubit({required this.mediaToolsService, this.componentManager})
    : super(const ToolsState());

  Future<void> selectAndAnalyzeFile(String filePath) async {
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
        clearError: true,
        clearResult: true,
        clearMissingComponents: true,
      ),
    );

    try {
      final analysis = await mediaToolsService.analyzeFile(filePath);
      emit(state.copyWith(analysis: analysis, isAnalyzing: false));
    } catch (e) {
      emit(
        state.copyWith(
          isAnalyzing: false,
          error: 'Error al analizar archivo: $e',
        ),
      );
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
    final outPath = p.join(dir, '${base}_remux.$targetExtension');

    emit(
      state.copyWith(
        isProcessing: true,
        activeOperation: 'Remux Instantáneo ($targetExtension)',
        clearError: true,
      ),
    );

    try {
      await mediaToolsService.remuxMedia(
        inputPath: inPath,
        outputPath: outPath,
      );
      emit(
        state.copyWith(
          isProcessing: false,
          lastResultPath: outPath,
          clearOperation: true,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isProcessing: false,
          error: 'Error en Remux: $e',
          clearOperation: true,
        ),
      );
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
    final outPath = p.join(dir, '${base}_clip.gif');

    emit(
      state.copyWith(
        isProcessing: true,
        activeOperation: 'Generando GIF optimizado...',
        clearError: true,
      ),
    );

    try {
      await mediaToolsService.createGif(
        inputPath: inPath,
        outputPath: outPath,
        startTime: startTime,
        duration: duration,
        fps: fps,
        width: width,
      );
      emit(
        state.copyWith(
          isProcessing: false,
          lastResultPath: outPath,
          clearOperation: true,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isProcessing: false,
          error: 'Error al crear GIF: $e',
          clearOperation: true,
        ),
      );
    }
  }

  Future<void> executeNormalizeAudio() async {
    if (state.selectedFilePath == null) return;
    final inPath = state.selectedFilePath!;
    final dir = p.dirname(inPath);
    final ext = p.extension(inPath);
    final base = p.basenameWithoutExtension(inPath);
    final outPath = p.join(dir, '${base}_normalized$ext');

    emit(
      state.copyWith(
        isProcessing: true,
        activeOperation: 'Normalizando volumen (EBU R128)...',
        clearError: true,
      ),
    );

    try {
      await mediaToolsService.normalizeAudio(
        inputPath: inPath,
        outputPath: outPath,
      );
      emit(
        state.copyWith(
          isProcessing: false,
          lastResultPath: outPath,
          clearOperation: true,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isProcessing: false,
          error: 'Error al normalizar audio: $e',
          clearOperation: true,
        ),
      );
    }
  }

  Future<void> executeExtractAudio({String format = 'mp3'}) async {
    if (state.selectedFilePath == null) return;
    final inPath = state.selectedFilePath!;
    final dir = p.dirname(inPath);
    final base = p.basenameWithoutExtension(inPath);
    final outPath = p.join(dir, '${base}_audio.$format');

    emit(
      state.copyWith(
        isProcessing: true,
        activeOperation: 'Extrayendo audio ($format 320k)...',
        clearError: true,
      ),
    );

    try {
      await mediaToolsService.extractAudio(
        inputPath: inPath,
        outputPath: outPath,
        format: format,
      );
      emit(
        state.copyWith(
          isProcessing: false,
          lastResultPath: outPath,
          clearOperation: true,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isProcessing: false,
          error: 'Error al extraer audio: $e',
          clearOperation: true,
        ),
      );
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
    final outPath = p.join(dir, '${base}_trim$ext');

    emit(
      state.copyWith(
        isProcessing: true,
        activeOperation: exactReencode
            ? 'Recortando con precisión frame-perfect...'
            : 'Recortando rápidamente (-c copy)...',
        clearError: true,
      ),
    );

    try {
      await mediaToolsService.trimMedia(
        inputPath: inPath,
        outputPath: outPath,
        startTime: startTime,
        endTime: endTime,
        exactReencode: exactReencode,
      );
      emit(
        state.copyWith(
          isProcessing: false,
          lastResultPath: outPath,
          clearOperation: true,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isProcessing: false,
          error: 'Error al recortar: $e',
          clearOperation: true,
        ),
      );
    }
  }

  Future<void> executeConvertToVertical({String mode = 'blur'}) async {
    if (state.selectedFilePath == null) return;
    final inPath = state.selectedFilePath!;
    final dir = p.dirname(inPath);
    final base = p.basenameWithoutExtension(inPath);
    final outPath = p.join(dir, '${base}_9x16.mp4');

    emit(
      state.copyWith(
        isProcessing: true,
        activeOperation: 'Convirtiendo a formato vertical 9:16 ($mode)...',
        clearError: true,
      ),
    );

    try {
      await mediaToolsService.convertToVertical916(
        inputPath: inPath,
        outputPath: outPath,
        mode: mode,
      );
      emit(
        state.copyWith(
          isProcessing: false,
          lastResultPath: outPath,
          clearOperation: true,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isProcessing: false,
          error: 'Error al convertir a 9:16: $e',
          clearOperation: true,
        ),
      );
    }
  }

  Future<bool?> executeVerifyIntegrity() async {
    if (state.selectedFilePath == null) return null;
    final inPath = state.selectedFilePath!;

    emit(
      state.copyWith(
        isProcessing: true,
        activeOperation: 'Verificando integridad del archivo con FFmpeg...',
        clearError: true,
      ),
    );

    try {
      final isValid = await mediaToolsService.verifyIntegrity(inPath);
      emit(
        state.copyWith(
          isProcessing: false,
          clearOperation: true,
          error: isValid
              ? null
              : 'Se detectaron posibles errores o corrupción en el archivo.',
          lastResultPath: isValid ? inPath : null,
        ),
      );
      return isValid;
    } catch (e) {
      emit(
        state.copyWith(
          isProcessing: false,
          error: 'Error al verificar archivo: $e',
          clearOperation: true,
        ),
      );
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
    final outPath = p.join(dir, '${base}_sheet_${columns}x$rows.jpg');

    emit(
      state.copyWith(
        isProcessing: true,
        activeOperation: 'Generando hoja de contactos (${columns}x$rows)...',
        clearError: true,
      ),
    );

    try {
      await mediaToolsService.generateContactSheet(
        inputPath: inPath,
        outputPath: outPath,
        columns: columns,
        rows: rows,
      );
      emit(
        state.copyWith(
          isProcessing: false,
          lastResultPath: outPath,
          clearOperation: true,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isProcessing: false,
          error: 'Error al generar miniaturas: $e',
          clearOperation: true,
        ),
      );
    }
  }

  Future<SilenceAnalysisResult?> executeDetectSilences({
    double noiseDb = -30,
    double minDurationSec = 1.5,
  }) async {
    if (state.selectedFilePath == null) return null;
    final inPath = state.selectedFilePath!;

    emit(
      state.copyWith(
        isProcessing: true,
        activeOperation: 'Analizando intervalos de silencio con FFmpeg...',
        clearError: true,
      ),
    );

    try {
      final res = await mediaToolsService.detectSilences(
        inputPath: inPath,
        noiseDb: noiseDb,
        minDurationSec: minDurationSec,
      );
      emit(state.copyWith(isProcessing: false, clearOperation: true));
      return res;
    } catch (e) {
      emit(
        state.copyWith(
          isProcessing: false,
          error: 'Error al detectar silencios: $e',
          clearOperation: true,
        ),
      );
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
    final ext = p.extension(inPath);
    final base = p.basenameWithoutExtension(inPath);
    final outPath = p.join(dir, '${base}_no_silence$ext');

    emit(
      state.copyWith(
        isProcessing: true,
        activeOperation:
            'Eliminando silencios del archivo (-af silenceremove)...',
        clearError: true,
      ),
    );

    try {
      await mediaToolsService.removeSilences(
        inputPath: inPath,
        outputPath: outPath,
        noiseDb: noiseDb,
        minDurationSec: minDurationSec,
      );
      emit(
        state.copyWith(
          isProcessing: false,
          lastResultPath: outPath,
          clearOperation: true,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isProcessing: false,
          error: 'Error al eliminar silencios: $e',
          clearOperation: true,
        ),
      );
    }
  }

  void clearSelection() {
    emit(const ToolsState());
  }
}
