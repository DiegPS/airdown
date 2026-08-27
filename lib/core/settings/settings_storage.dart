import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../diagnostics/app_diagnostics.dart';

class SettingsStorage {
  final String storageDirectoryPath;
  Future<void> _writeChain = Future<void>.value();

  SettingsStorage({required this.storageDirectoryPath});

  String get _settingsPath => p.join(storageDirectoryPath, 'settings.json');
  String get _backupPath => p.join(storageDirectoryPath, 'settings.json.bak');

  Future<Map<String, dynamic>?> load() async {
    for (final path in [_settingsPath, _backupPath]) {
      final file = File(path);
      if (!await file.exists()) continue;
      try {
        final decoded = jsonDecode(await file.readAsString());
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
      } catch (error, stackTrace) {
        AppDiagnostics.record(
          'settings.load_failed',
          error: error,
          stackTrace: stackTrace,
          data: {'source': p.basename(path)},
        );
        // Try the backup before falling back to application defaults.
      }
    }
    return null;
  }

  Future<void> save(Map<String, dynamic> settings) {
    final payload = jsonEncode(settings);
    final operation = _writeChain
        .catchError((_) {})
        .then((_) => _writeAtomically(payload));
    _writeChain = operation.catchError((_) {});
    return operation;
  }

  Future<void> _writeAtomically(String payload) async {
    final directory = Directory(storageDirectoryPath);
    await directory.create(recursive: true);

    final target = File(_settingsPath);
    final temporary = File('$_settingsPath.tmp');
    final backup = File(_backupPath);

    await temporary.writeAsString(payload, flush: true);
    if (await backup.exists()) await backup.delete();
    if (await target.exists()) await target.rename(backup.path);

    try {
      await temporary.rename(target.path);
    } catch (error, stackTrace) {
      AppDiagnostics.record(
        'settings.atomic_replace_failed',
        level: AppDiagnosticLevel.error,
        error: error,
        stackTrace: stackTrace,
      );
      if (await backup.exists() && !await target.exists()) {
        await backup.rename(target.path);
      }
      rethrow;
    }
  }

  Future<void> flush() => _writeChain;
}
