import 'package:airdown/core/components/component_manager.dart';
import 'package:airdown/core/components/component_models.dart';
import 'package:airdown/core/tools/media_tools_service.dart';
import 'package:airdown/state/tools_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockComponentManager extends Mock implements ComponentManager {}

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
}
