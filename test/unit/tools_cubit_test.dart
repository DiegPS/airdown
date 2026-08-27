import 'dart:async';

import 'package:airdown/core/components/component_manager.dart';
import 'package:airdown/core/components/component_models.dart';
import 'package:airdown/core/tools/media_analysis_model.dart';
import 'package:airdown/core/tools/media_tools_service.dart';
import 'package:airdown/state/tools_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockComponentManager extends Mock implements ComponentManager {}

class MockMediaToolsService extends Mock implements MediaToolsService {}

void main() {
  test('requests FFmpeg installation before analyzing a local file', () async {
    final manager = MockComponentManager();
    when(() => manager.checkMissingRequirements(any()))
        .thenAnswer((_) async => [ComponentType.ffmpeg]);
    final cubit = ToolsCubit(
      componentManager: manager,
      mediaToolsService: MediaToolsService(
        ffmpegExecutablePath: 'ffmpeg.exe',
        ffprobeExecutablePath: 'ffprobe.exe',
      ),
    );

    await cubit.selectAndAnalyzeFile('C:/Videos/sample.mp4');

    expect(cubit.state.selectedFilePath, 'C:/Videos/sample.mp4');
    expect(cubit.state.missingComponents, [ComponentType.ffmpeg]);
    expect(cubit.state.isAnalyzing, isFalse);
    await cubit.close();
  });

  test('analyzes a file and exposes measured metadata', () async {
    final service = MockMediaToolsService();
    const analysis = MediaFileAnalysis(
      filePath: 'C:/Videos/sample.mp4',
      fileName: 'sample.mp4',
      fileSizeBytes: 100,
      videoCodec: 'H264',
    );
    when(() => service.analyzeFile(any())).thenAnswer((_) async => analysis);
    when(() => service.shutdown()).thenAnswer((_) async {});
    final cubit = ToolsCubit(mediaToolsService: service);

    await cubit.selectAndAnalyzeFile(analysis.filePath);

    expect(cubit.state.analysis, analysis);
    expect(cubit.state.isAnalyzing, isFalse);
    expect(cubit.state.error, isNull);
    await cubit.close();
  });

  test(
    'normalization reports progress and completes with the result path',
    () async {
      final service = MockMediaToolsService();
      const analysis = MediaFileAnalysis(
        filePath: 'C:/Videos/podcast.mp3',
        fileName: 'podcast.mp3',
        fileSizeBytes: 100,
        durationSeconds: 60,
        audioCodec: 'MP3',
      );
      when(() => service.analyzeFile(any())).thenAnswer((_) async => analysis);
      when(() => service.shutdown()).thenAnswer((_) async {});
      when(
        () => service.normalizeAudio(
          inputPath: any(named: 'inputPath'),
          outputPath: any(named: 'outputPath'),
          durationSeconds: any(named: 'durationSeconds'),
          onProgress: any(named: 'onProgress'),
        ),
      ).thenAnswer((invocation) async {
        final progress =
            invocation.namedArguments[#onProgress] as MediaProgressCallback?;
        progress?.call(
          const MediaOperationProgress(
            fraction: 0.5,
            processedSeconds: 30,
            speed: '2x',
          ),
        );
      });
      final cubit = ToolsCubit(mediaToolsService: service);
      await cubit.selectAndAnalyzeFile(analysis.filePath);

      await cubit.executeNormalizeAudio();

      expect(cubit.state.isProcessing, isFalse);
      expect(cubit.state.operationProgress, 1);
      expect(
        cubit.state.lastResultPath?.replaceAll('\\', '/'),
        'C:/Videos/podcast_normalized.mp3',
      );
      await cubit.close();
    },
  );

  test(
    'original audio extraction uses a valid codec-aware extension',
    () async {
      final service = MockMediaToolsService();
      const analysis = MediaFileAnalysis(
        filePath: 'C:/Videos/interview.webm',
        fileName: 'interview.webm',
        fileSizeBytes: 100,
        audioCodec: 'OPUS',
        videoCodec: 'VP9',
      );
      when(() => service.analyzeFile(any())).thenAnswer((_) async => analysis);
      when(() => service.shutdown()).thenAnswer((_) async {});
      when(
        () => service.extractAudio(
          inputPath: any(named: 'inputPath'),
          outputPath: any(named: 'outputPath'),
          format: any(named: 'format'),
          durationSeconds: any(named: 'durationSeconds'),
          onProgress: any(named: 'onProgress'),
        ),
      ).thenAnswer((_) async {});
      final cubit = ToolsCubit(mediaToolsService: service);
      await cubit.selectAndAnalyzeFile(analysis.filePath);

      await cubit.executeExtractAudio(format: 'copy');

      final invocation =
          verify(
                () => service.extractAudio(
                  inputPath: any(named: 'inputPath'),
                  outputPath: captureAny(named: 'outputPath'),
                  format: 'copy',
                  durationSeconds: any(named: 'durationSeconds'),
                  onProgress: any(named: 'onProgress'),
                ),
              ).captured.single
              as String;
      expect(invocation.replaceAll('\\', '/'), endsWith('_audio.opus'));
      await cubit.close();
    },
  );

  test(
    'cancels an active local-file analysis without keeping stale data',
    () async {
      final service = MockMediaToolsService();
      final pending = Completer<MediaFileAnalysis>();
      when(() => service.analyzeFile(any())).thenAnswer((_) => pending.future);
      when(() => service.cancelActiveOperation()).thenAnswer((_) async {});
      when(() => service.shutdown()).thenAnswer((_) async {});
      final cubit = ToolsCubit(mediaToolsService: service);

      final analysis = cubit.selectAndAnalyzeFile('C:/Videos/slow.mkv');
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.isAnalyzing, isTrue);

      await cubit.cancelAnalysis();
      pending.completeError(const MediaOperationCancelledException());
      await analysis;

      expect(cubit.state.isAnalyzing, isFalse);
      expect(cubit.state.analysis, isNull);
      expect(cubit.state.errorCode, isNull);
      verify(() => service.cancelActiveOperation()).called(1);
      await cubit.close();
    },
  );
}
