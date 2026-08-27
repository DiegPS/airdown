import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../diagnostics/app_diagnostics.dart';
import 'download_job.dart';

class DownloadHistoryStorage {
  final String storageDirectoryPath;
  final Future<void> Function(String source, String destination)? renameFile;
  Future<void> _writeChain = Future<void>.value();

  DownloadHistoryStorage({required this.storageDirectoryPath, this.renameFile});

  String get _historyFilePath => p.join(storageDirectoryPath, 'history.json');
  String get _backupFilePath =>
      p.join(storageDirectoryPath, 'history.json.bak');

  Future<List<DownloadJob>> loadHistory() async {
    for (final path in [_historyFilePath, _backupFilePath]) {
      final file = File(path);
      if (!await file.exists()) continue;
      try {
        final content = await file.readAsString();
        if (content.trim().isEmpty) continue;

        final dynamic decoded = jsonDecode(content);
        if (decoded is List) {
          return decoded
              .whereType<Map<String, dynamic>>()
              .map((entry) => DownloadJob.fromJson(entry))
              .toList();
        }
      } catch (error, stackTrace) {
        AppDiagnostics.record(
          'history.load_failed',
          error: error,
          stackTrace: stackTrace,
          data: {'source': p.basename(path)},
        );
        // Continue with the backup copy.
      }
    }
    return [];
  }

  Future<void> saveHistory(List<DownloadJob> jobs) {
    final jsonString = jsonEncode(
      jobs.map((job) => job.toJson()).toList(growable: false),
    );
    final operation = _writeChain
        .catchError((_) {})
        .then((_) => _writeAtomically(jsonString));
    _writeChain = operation.catchError((_) {});
    return operation;
  }

  Future<void> _writeAtomically(String jsonString) async {
    final dir = Directory(storageDirectoryPath);
    await dir.create(recursive: true);

    final target = File(_historyFilePath);
    final temporary = File('$_historyFilePath.tmp');
    final backup = File(_backupFilePath);
    await temporary.writeAsString(jsonString, flush: true);

    if (await backup.exists()) await backup.delete();
    if (await target.exists()) await _rename(target.path, backup.path);
    try {
      await _rename(temporary.path, target.path);
    } catch (error, stackTrace) {
      AppDiagnostics.record(
        'history.atomic_replace_failed',
        level: AppDiagnosticLevel.error,
        error: error,
        stackTrace: stackTrace,
      );
      if (await backup.exists() && !await target.exists()) {
        await _rename(backup.path, target.path);
      }
      rethrow;
    }
  }

  Future<void> _rename(String source, String destination) async {
    if (renameFile != null) return renameFile!(source, destination);
    await File(source).rename(destination);
  }

  Future<void> flush() => _writeChain;
}
