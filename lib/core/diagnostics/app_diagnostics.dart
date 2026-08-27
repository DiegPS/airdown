import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

enum AppDiagnosticLevel { info, warning, error }

class AppDiagnostics {
  static const int _maximumLogBytes = 1024 * 1024;
  static final List<String> _buffer = [];
  static File? _logFile;
  static Future<void> _writes = Future.value();

  static String? get logPath => _logFile?.path;

  static Future<void> initialize(String appDataPath) async {
    try {
      final directory = Directory(p.join(appDataPath, 'logs'));
      await directory.create(recursive: true);
      _logFile = File(p.join(directory.path, 'diagnostics.jsonl'));
      await _rotateIfNeeded();
      if (_buffer.isNotEmpty) {
        await _logFile!.writeAsString(
          '${_buffer.join('\n')}\n',
          mode: FileMode.append,
          flush: true,
        );
        _buffer.clear();
      }
    } catch (_) {
      _logFile = null;
    }
  }

  static void record(
    String event, {
    AppDiagnosticLevel level = AppDiagnosticLevel.warning,
    Object? error,
    StackTrace? stackTrace,
    Map<String, Object?> data = const {},
  }) {
    final line = jsonEncode({
      'timestamp': DateTime.now().toUtc().toIso8601String(),
      'level': level.name,
      'event': event,
      if (error != null) 'error': error.toString(),
      if (stackTrace != null) 'stackTrace': stackTrace.toString(),
      if (data.isNotEmpty) 'data': data,
    });
    final file = _logFile;
    if (file == null) {
      _buffer.add(line);
      if (_buffer.length > 100) _buffer.removeAt(0);
      return;
    }
    _writes = _writes.then((_) async {
      try {
        await _rotateIfNeeded();
        await file.writeAsString('$line\n', mode: FileMode.append, flush: true);
      } catch (_) {
        // Diagnostics must never interfere with the user operation being logged.
      }
    });
    unawaited(_writes);
  }

  static Future<void> _rotateIfNeeded() async {
    final file = _logFile;
    if (file == null || !await file.exists()) return;
    if (await file.length() < _maximumLogBytes) return;
    final previous = File('${file.path}.previous');
    if (await previous.exists()) await previous.delete();
    await file.rename(previous.path);
  }
}
