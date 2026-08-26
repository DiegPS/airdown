import 'dart:io';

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

  @override
  Future<ProcessResult> run(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
    Map<String, String>? environment,
    bool includeParentEnvironment = true,
    bool runInShell = false,
  }) async {
    _started(executable);
    try {
      return await delegate.run(
        executable,
        arguments,
        workingDirectory: workingDirectory,
        environment: environment,
        includeParentEnvironment: includeParentEnvironment,
        runInShell: runInShell,
      );
    } finally {
      _finished(executable);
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
    _started(executable);
    try {
      final process = await delegate.start(
        executable,
        arguments,
        workingDirectory: workingDirectory,
        environment: environment,
        includeParentEnvironment: includeParentEnvironment,
        mode: mode,
      );
      process.exitCode.whenComplete(() => _finished(executable));
      return process;
    } catch (_) {
      _finished(executable);
      rethrow;
    }
  }
}
