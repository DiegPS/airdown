import 'dart:async';
import 'dart:io';

import '../diagnostics/app_diagnostics.dart';

abstract class ProcessRunner {
  Future<ProcessResult> run(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
    Map<String, String>? environment,
    bool includeParentEnvironment = true,
    bool runInShell = false,
  });

  Future<Process> start(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
    Map<String, String>? environment,
    bool includeParentEnvironment = true,
    ProcessStartMode mode = ProcessStartMode.normal,
  });
}

class SystemProcessRunner implements ProcessRunner {
  const SystemProcessRunner();

  @override
  Future<ProcessResult> run(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
    Map<String, String>? environment,
    bool includeParentEnvironment = true,
    bool runInShell = false,
  }) {
    return Process.run(
      executable,
      arguments,
      workingDirectory: workingDirectory,
      environment: environment,
      includeParentEnvironment: includeParentEnvironment,
      runInShell: runInShell,
    );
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
    return Process.start(
      executable,
      arguments,
      workingDirectory: workingDirectory,
      environment: environment,
      includeParentEnvironment: includeParentEnvironment,
      mode: mode,
    );
  }
}

/// Tracks processes launched by AirDown so component updates never replace an
/// executable while a download or media operation is still using it.
class TrackingProcessRunner implements ProcessRunner {
  final ProcessRunner delegate;
  final Map<String, int> _activeExecutables = {};
  final Map<int, Process> _activeProcesses = {};

  TrackingProcessRunner({this.delegate = const SystemProcessRunner()});

  String _key(String executable) =>
      File(executable).absolute.path.toLowerCase();

  void _started(String executable) {
    final key = _key(executable);
    _activeExecutables[key] = (_activeExecutables[key] ?? 0) + 1;
  }

  void _finished(String executable) {
    final key = _key(executable);
    final remaining = (_activeExecutables[key] ?? 1) - 1;
    if (remaining <= 0) {
      _activeExecutables.remove(key);
    } else {
      _activeExecutables[key] = remaining;
    }
  }

  bool hasActiveProcessesUnder(String directory) {
    final root =
        '${Directory(directory).absolute.path.toLowerCase()}${Platform.pathSeparator}';
    return _activeExecutables.keys.any((path) => path.startsWith(root));
  }

  void _trackProcess(String executable, Process process) {
    _started(executable);
    _activeProcesses[process.pid] = process;
    process.exitCode.whenComplete(() {
      _activeProcesses.remove(process.pid);
      _finished(executable);
    });
  }

  Future<void> terminateActiveProcesses({
    required bool force,
    Duration timeout = const Duration(seconds: 2),
  }) async {
    final processes = _activeProcesses.values.toList(growable: false);
    await Future.wait(
      processes.map((process) async {
        if (Platform.isWindows) {
          try {
            final result = await Process.run('taskkill', [
              '/PID',
              '${process.pid}',
              '/T',
              if (force) '/F',
            ]).timeout(const Duration(seconds: 1));
            if (result.exitCode == 0) {
              await process.exitCode.timeout(timeout);
              return;
            }
          } catch (error, stackTrace) {
            AppDiagnostics.record(
              'process.tracked_taskkill_failed',
              error: error,
              stackTrace: stackTrace,
              data: {'pid': process.pid},
            );
          }
        } else {
          process.kill(force ? ProcessSignal.sigkill : ProcessSignal.sigterm);
        }

        try {
          await process.exitCode.timeout(timeout);
        } on TimeoutException {
          process.kill(ProcessSignal.sigkill);
          try {
            await process.exitCode.timeout(const Duration(seconds: 1));
          } catch (error, stackTrace) {
            AppDiagnostics.record(
              'process.tracked_exit_wait_failed',
              error: error,
              stackTrace: stackTrace,
              data: {'pid': process.pid},
            );
          }
        }
      }),
    );
  }

  @override
  Future<ProcessResult> run(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
    Map<String, String>? environment,
    bool includeParentEnvironment = true,
    bool runInShell = false,
  }) async {
    if (runInShell) {
      _started(executable);
      try {
        return await delegate.run(
          executable,
          arguments,
          workingDirectory: workingDirectory,
          environment: environment,
          includeParentEnvironment: includeParentEnvironment,
          runInShell: true,
        );
      } finally {
        _finished(executable);
      }
    }

    try {
      final process = await delegate.start(
        executable,
        arguments,
        workingDirectory: workingDirectory,
        environment: environment,
        includeParentEnvironment: includeParentEnvironment,
        mode: ProcessStartMode.normal,
      );
      _trackProcess(executable, process);
      final stdoutFuture = process.stdout
          .transform(systemEncoding.decoder)
          .join();
      final stderrFuture = process.stderr
          .transform(systemEncoding.decoder)
          .join();
      final exitCode = await process.exitCode;
      return ProcessResult(
        process.pid,
        exitCode,
        await stdoutFuture,
        await stderrFuture,
      );
    } catch (_) {
      // The process is registered only after a successful start.
      rethrow;
    }
  }

  @override
  Future<Process> start(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
    Map<String, String>? environment,
    bool includeParentEnvironment = true,
    ProcessStartMode mode = ProcessStartMode.normal,
  }) async {
    final process = await delegate.start(
      executable,
      arguments,
      workingDirectory: workingDirectory,
      environment: environment,
      includeParentEnvironment: includeParentEnvironment,
      mode: mode,
    );
    _trackProcess(executable, process);
    return process;
  }
}
