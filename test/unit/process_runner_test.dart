import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:airdown/core/components/process_runner.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockProcessRunner extends Mock implements ProcessRunner {}

class MockProcess extends Mock implements Process {}

void main() {
  setUpAll(() {
    registerFallbackValue(ProcessStartMode.normal);
  });

  test('run keeps a handle until the child process has exited', () async {
    final delegate = MockProcessRunner();
    final process = MockProcess();
    final exitCode = Completer<int>();
    when(() => process.pid).thenReturn(43210);
    when(() => process.stdout)
        .thenAnswer((_) => Stream<List<int>>.value(utf8.encode('stdout')));
    when(() => process.stderr)
        .thenAnswer((_) => Stream<List<int>>.value(utf8.encode('stderr')));
    when(() => process.exitCode).thenAnswer((_) => exitCode.future);
    when(
      () => delegate.start(
        any(),
        any(),
        workingDirectory: any(named: 'workingDirectory'),
        environment: any(named: 'environment'),
        includeParentEnvironment: any(named: 'includeParentEnvironment'),
        mode: any(named: 'mode'),
      ),
    ).thenAnswer((_) async => process);
    final runner = TrackingProcessRunner(delegate: delegate);
    final executable = Platform.isWindows
        ? r'C:\AirDown\components\ffmpeg\current\ffprobe.exe'
        : '/tmp/AirDown/components/ffmpeg/current/ffprobe';
    final componentRoot = Platform.isWindows
        ? r'C:\AirDown\components'
        : '/tmp/AirDown/components';

    final resultFuture = runner.run(executable, const ['-version']);
    await Future<void>.delayed(Duration.zero);
    expect(runner.hasActiveProcessesUnder(componentRoot), isTrue);

    exitCode.complete(7);
    final result = await resultFuture;
    await Future<void>.delayed(Duration.zero);

    expect(result.pid, 43210);
    expect(result.exitCode, 7);
    expect(result.stdout, 'stdout');
    expect(result.stderr, 'stderr');
    expect(runner.hasActiveProcessesUnder(componentRoot), isFalse);
  });
}
