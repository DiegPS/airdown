import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_localizations.dart';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:airdown/core/components/process_runner.dart';
import 'package:airdown/core/tools/media_analysis_model.dart';
import 'package:airdown/core/tools/media_tools_service.dart';
import 'package:airdown/state/tools_cubit.dart';
import 'package:airdown/ui/views/tools_view.dart';

class MockProcessRunner implements ProcessRunner {
  final Map<String, ProcessResult> responses;
  final List<List<String>> recordedCalls = [];

  MockProcessRunner(this.responses);

  @override
  Future<ProcessResult> run(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
    Map<String, String>? environment,
    bool includeParentEnvironment = true,
    bool runInShell = false,
  }) async {
    recordedCalls.add([executable, ...arguments]);
    for (final key in responses.keys) {
      if (arguments.any((arg) => arg.contains(key))) {
        return responses[key]!;
      }
    }
    return ProcessResult(1234, 0, '{}', '');
  }

  @override
  Future<Process> start(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
    Map<String, String>? environment,
    bool includeParentEnvironment = true,
    ProcessStartMode mode = ProcessStartMode.normal,
  }) {
    throw UnimplementedError();
  }
}

void main() {
  group('ToolsView Widget Tests', () {
    testWidgets(
      'renders State 1 (No file selected) with dropzone, quick access and catalog',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final runner = MockProcessRunner({});
        final service = MediaToolsService(
          ffmpegExecutablePath: 'ffmpeg.exe',
          ffprobeExecutablePath: 'ffprobe.exe',
          processRunner: runner,
        );
        final toolsCubit = ToolsCubit(mediaToolsService: service);

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('es'),
            localizationsDelegates: testLocalizationsDelegates,
            supportedLocales: testSupportedLocales,
            home: Scaffold(
              body: BlocProvider<ToolsCubit>.value(
                value: toolsCubit,
                child: const ToolsView(),
              ),
            ),
          ),
        );

        expect(find.text('Herramientas'), findsOneWidget);
        expect(
          find.textContaining('Arrastra un archivo multimedia'),
          findsOneWidget,
        );
        expect(find.text('Analizar Archivo'), findsOneWidget);
        expect(find.text('Examinar'), findsOneWidget);
        expect(find.byType(DropTarget), findsOneWidget);
        expect(find.text('Acceso rápido'), findsOneWidget);
        expect(find.text('Todas las herramientas'), findsOneWidget);

        // Catalog tools
        expect(find.text('Remux Instantáneo'), findsOneWidget);
        expect(find.text('Crear GIF Optimizado'), findsOneWidget);
        expect(find.text('Normalizar Audio (EBU R128)'), findsOneWidget);
        expect(find.text('Extraer Pista de Audio'), findsOneWidget);

        final quickRemuxLabel = find.text('Remux').first;
        final sizeBeforeHover = tester.getSize(quickRemuxLabel);
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: Offset.zero);
        addTearDown(mouse.removePointer);
        await mouse.moveTo(tester.getCenter(quickRemuxLabel));
        await tester.pump(const Duration(milliseconds: 200));

        expect(tester.getSize(quickRemuxLabel), sizeBeforeHover);
      },
    );

    testWidgets(
      'renders State 2 (File Loaded) with File Inspector and Smart Recommendations',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        const mockAnalysis = MediaFileAnalysis(
          filePath: 'C:\\Videos\\stream.mkv',
          fileName: 'stream.mkv',
          fileSizeBytes: 2400000000,
          durationSeconds: 3600,
          containerFormat: 'matroska,webm',
          videoCodec: 'h264',
          videoResolution: '1920x1080',
          fps: 60,
          videoBitrateKbps: 5000,
          audioCodec: 'aac',
          audioSampleRate: 48000,
          audioChannels: 2,
          audioTracks: ['Spanish', 'English'],
          subtitleTracks: ['mov_text (Spanish)'],
        );

        final runner = MockProcessRunner({});
        final service = MediaToolsService(
          ffmpegExecutablePath: 'ffmpeg.exe',
          ffprobeExecutablePath: 'ffprobe.exe',
          processRunner: runner,
        );
        final toolsCubit = ToolsCubit(mediaToolsService: service);
        toolsCubit.emit(
          const ToolsState(
            selectedFilePath: 'C:\\Videos\\stream.mkv',
            analysis: mockAnalysis,
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('es'),
            localizationsDelegates: testLocalizationsDelegates,
            supportedLocales: testSupportedLocales,
            home: Scaffold(
              body: BlocProvider<ToolsCubit>.value(
                value: toolsCubit,
                child: const ToolsView(),
              ),
            ),
          ),
        );

        // Verify File Inspector
        expect(find.text('stream.mkv'), findsOneWidget);
        expect(find.text('Cambiar Archivo'), findsOneWidget);
        expect(find.textContaining('1920x1080 @ 60 FPS'), findsOneWidget);
        expect(find.textContaining('h264'), findsOneWidget);

        // Verify Smart Recommendations
        expect(find.text('Recomendaciones para este archivo'), findsOneWidget);
        expect(find.text('Convertir a MP4 sin recodificar'), findsOneWidget);
        expect(find.text('Remux a MP4'), findsOneWidget);

        // Tap action button and check dialog appears
        await tester.tap(find.text('Remux a MP4'));
        await tester.pumpAndSettle();

        expect(find.text('Iniciar Remux'), findsOneWidget);
        expect(find.text('.MP4 (Universal)'), findsOneWidget);
      },
    );
  });
}
