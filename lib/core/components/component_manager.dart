import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../diagnostics/app_diagnostics.dart';

import 'component_models.dart';
import 'process_runner.dart';

class ComponentManager {
  final String basePath;
  final ProcessRunner processRunner;
  final Map<ComponentType, Future<void>> _operationTails = {};

  ComponentManager({
    required this.basePath,
    this.processRunner = const SystemProcessRunner(),
  });

  String _getFolderName(ComponentType type) => switch (type) {
    ComponentType.ytDlp => 'yt-dlp',
    ComponentType.ffmpeg => 'ffmpeg',
    ComponentType.deno => 'deno',
  };

  String _getDefaultBinaryName(ComponentType type) => switch (type) {
    ComponentType.ytDlp => 'yt-dlp.exe',
    ComponentType.ffmpeg => 'ffmpeg.exe',
    ComponentType.deno => 'deno.exe',
  };

  String getExecutablePath(ComponentType type, {String? binaryName}) => p.join(
    basePath,
    _getFolderName(type),
    'current',
    binaryName ?? _getDefaultBinaryName(type),
  );

  String getComponentDirectory(ComponentType type, {String slot = 'current'}) =>
      p.join(basePath, _getFolderName(type), slot);

  Future<T> _withLock<T>(
    ComponentType type,
    Future<T> Function() action,
  ) async {
    final previous = _operationTails[type] ?? Future<void>.value();
    final gate = Completer<void>();
    _operationTails[type] = gate.future;
    await previous.catchError((_) {});
    try {
      return await action();
    } finally {
      gate.complete();
      if (identical(_operationTails[type], gate.future)) {
        _operationTails.remove(type);
      }
    }
  }

  Future<void> recoverInterruptedInstallations() async {
    for (final type in ComponentType.values) {
      await _withLock(type, () => _recoverInterruptedInstallation(type));
    }
  }

  Future<void> _recoverInterruptedInstallation(ComponentType type) async {
    final root = Directory(p.join(basePath, _getFolderName(type)));
    if (!await root.exists()) return;
    final current = Directory(p.join(root.path, 'current'));
    final next = Directory(p.join(root.path, 'new'));
    final previous = Directory(p.join(root.path, 'previous'));
    final rollback = Directory(p.join(root.path, 'rollback'));

    if (!await current.exists()) {
      if (await rollback.exists() && await previous.exists()) {
        await previous.rename(current.path);
        await rollback.rename(previous.path);
      } else if (await next.exists() && await _slotLooksComplete(type, next)) {
        await next.rename(current.path);
      } else if (await previous.exists()) {
        await previous.rename(current.path);
      }
    }

    if (await current.exists()) {
      if (await rollback.exists() && !await previous.exists()) {
        await rollback.rename(previous.path);
      } else if (await rollback.exists()) {
        await rollback.delete(recursive: true);
      }
      if (await next.exists()) await next.delete(recursive: true);
    }
    final journal = File(p.join(root.path, 'transaction.json'));
    if (await journal.exists()) await journal.delete();
  }

  Future<bool> _slotLooksComplete(
    ComponentType type,
    Directory directory,
  ) async {
    if (!await File(p.join(directory.path, _getDefaultBinaryName(type)))
        .exists()) {
      return false;
    }
    if (type == ComponentType.ffmpeg &&
        !await File(p.join(directory.path, 'ffprobe.exe')).exists()) {
      return false;
    }
    return File(p.join(directory.path, 'version.json')).exists();
  }

  Future<bool> isComponentInstalled(ComponentType type) async {
    final exe = File(getExecutablePath(type));
    if (!await exe.exists()) return false;
    if (type == ComponentType.ffmpeg) {
      return File(getExecutablePath(type, binaryName: 'ffprobe.exe')).exists();
    }
    return true;
  }

  Future<bool> hasPreviousVersion(ComponentType type) => _slotLooksComplete(
    type,
    Directory(getComponentDirectory(type, slot: 'previous')),
  );

  Future<InstallationResult> installSingleFileComponent({
    required ComponentType type,
    required String binaryName,
    required List<int> bytes,
    required String expectedSha256,
    required String version,
    String? sourceReleaseTag,
    String? releaseChannel,
    String? assetName,
    bool validateExecution = true,
  }) => _withLock(type, () async {
    final actualHash = sha256.convert(bytes).toString().toLowerCase();
    _verifyHash(expectedSha256, actualHash);
    final next = await _prepareNewDirectory(type);
    try {
      final binaryPath = p.join(next.path, binaryName);
      await File(binaryPath).writeAsBytes(bytes, flush: true);
      return await _validateAndPromote(
        type: type,
        next: next,
        fallbackVersion: version,
        sourceReleaseTag: sourceReleaseTag,
        releaseChannel: releaseChannel,
        assetName: assetName ?? binaryName,
        sha: actualHash,
        validateExecution: validateExecution,
      );
    } catch (_) {
      if (await next.exists()) await next.delete(recursive: true);
      rethrow;
    }
  });

  Future<InstallationResult> installArchiveComponent({
    required ComponentType type,
    required List<int> zipBytes,
    required String expectedSha256,
    required String version,
    String? sourceReleaseTag,
    String? releaseChannel,
    String? assetName,
    bool validateExecution = true,
  }) => _withLock(type, () async {
    final actualHash = sha256.convert(zipBytes).toString().toLowerCase();
    _verifyHash(expectedSha256, actualHash);
    final next = await _prepareNewDirectory(type);
    try {
      _extractArchive(type, ZipDecoder().decodeBytes(zipBytes), next);
      return await _validateAndPromote(
        type: type,
        next: next,
        fallbackVersion: version,
        sourceReleaseTag: sourceReleaseTag,
        releaseChannel: releaseChannel,
        assetName: assetName,
        sha: actualHash,
        validateExecution: validateExecution,
      );
    } catch (error) {
      if (await next.exists()) await next.delete(recursive: true);
      if (error is ComponentValidationException ||
          error is ComponentHashMismatchException) {
        rethrow;
      }
      throw ComponentValidationException('Error al descomprimir ZIP: $error');
    }
  });

  Future<InstallationResult> installDownloadedFile({
    required ComponentType type,
    required File downloadFile,
    required bool isArchive,
    required String expectedSha256,
    required String sourceReleaseTag,
    required String releaseChannel,
    required String assetName,
  }) => _withLock(type, () async {
    final actualHash = (await sha256.bind(downloadFile.openRead()).first)
        .toString()
        .toLowerCase();
    _verifyHash(expectedSha256, actualHash);
    final next = await _prepareNewDirectory(type);
    try {
      if (isArchive) {
        final input = InputFileStream(downloadFile.path);
        try {
          final archive = ZipDecoder().decodeStream(input);
          _extractArchive(type, archive, next);
        } finally {
          input.closeSync();
        }
      } else {
        final target = File(p.join(next.path, _getDefaultBinaryName(type)));
        await downloadFile.openRead().pipe(target.openWrite());
      }
      return await _validateAndPromote(
        type: type,
        next: next,
        fallbackVersion: sourceReleaseTag,
        sourceReleaseTag: sourceReleaseTag,
        releaseChannel: releaseChannel,
        assetName: assetName,
        sha: actualHash,
        validateExecution: true,
      );
    } catch (error) {
      if (await next.exists()) await next.delete(recursive: true);
      if (error is ComponentValidationException ||
          error is ComponentHashMismatchException) {
        rethrow;
      }
      throw ComponentValidationException(
        'No se pudo instalar $assetName: $error',
      );
    }
  });

  void _verifyHash(String expected, String actual) {
    final normalized = expected
        .replaceFirst(RegExp(r'^sha256:'), '')
        .toLowerCase();
    if (normalized != actual) {
      throw ComponentHashMismatchException(
        expected: normalized,
        actual: actual,
      );
    }
  }

  Future<Directory> _prepareNewDirectory(ComponentType type) async {
    await _recoverInterruptedInstallation(type);
    final next = Directory(getComponentDirectory(type, slot: 'new'));
    if (await next.exists()) await next.delete(recursive: true);
    await next.create(recursive: true);
    return next;
  }

  void _extractArchive(ComponentType type, Archive archive, Directory next) {
    try {
      for (final entry in archive) {
        if (!entry.isFile) continue;
        final name = p.basename(entry.name);
        final lower = name.toLowerCase();
        final wanted = switch (type) {
          ComponentType.ffmpeg =>
            lower == 'ffmpeg.exe' ||
                lower == 'ffprobe.exe' ||
                lower == 'ffplay.exe',
          ComponentType.deno => lower == 'deno.exe',
          ComponentType.ytDlp => lower == 'yt-dlp.exe',
        };
        if (!wanted) continue;
        final output = OutputFileStream(p.join(next.path, name));
        try {
          entry.writeContent(output);
        } finally {
          output.closeSync();
        }
      }
    } finally {
      archive.clearSync();
    }
  }

  Future<InstallationResult> _validateAndPromote({
    required ComponentType type,
    required Directory next,
    required String fallbackVersion,
    required String? sourceReleaseTag,
    required String? releaseChannel,
    required String? assetName,
    required String sha,
    required bool validateExecution,
  }) async {
    final primary = p.join(next.path, _getDefaultBinaryName(type));
    if (!await File(primary).exists()) {
      throw ComponentValidationException(
        'El paquete no contiene ${_getDefaultBinaryName(type)}.',
      );
    }
    if (type == ComponentType.ffmpeg &&
        !await File(p.join(next.path, 'ffprobe.exe')).exists()) {
      throw ComponentValidationException(
        'El paquete de FFmpeg no contiene ffprobe.exe.',
      );
    }
    if (validateExecution) {
      await _validateBinary(type, primary);
      if (type == ComponentType.ffmpeg) {
        await _validateBinary(
          type,
          p.join(next.path, 'ffprobe.exe'),
          customArgs: const ['-version'],
        );
      }
    }
    final binaryVersion = await _detectBinaryVersion(type, primary);
    if (validateExecution && (binaryVersion == null || binaryVersion.isEmpty)) {
      throw ComponentValidationException(
        'El ejecutable no reportó una versión válida.',
      );
    }
    final resolvedVersion = binaryVersion ?? fallbackVersion;
    final metadata = ComponentInstallationMetadata(
      binaryVersion: resolvedVersion,
      sourceReleaseTag: sourceReleaseTag,
      releaseChannel: releaseChannel,
      assetName: assetName,
      sha256: sha,
      installedAt: DateTime.now(),
    );
    await File(p.join(next.path, 'version.json'))
        .writeAsString(jsonEncode(metadata.toJson()), flush: true);
    await _promoteNewToCurrent(type, next);
    return InstallationResult(success: true, version: resolvedVersion);
  }

  Future<void> _validateBinary(
    ComponentType type,
    String binaryPath, {
    List<String>? customArgs,
  }) async {
    final args =
        customArgs ??
        (type == ComponentType.ffmpeg
            ? const ['-version']
            : const ['--version']);
    try {
      final result = await processRunner.run(binaryPath, args);
      if (result.exitCode != 0) {
        throw ComponentValidationException(
          'Validación falló con código ${result.exitCode}: ${result.stderr}',
        );
      }
    } catch (error) {
      if (error is ComponentValidationException) rethrow;
      throw ComponentValidationException(
        'No se pudo ejecutar el binario: $error',
      );
    }
  }

  Future<String?> _detectBinaryVersion(ComponentType type, String path) async {
    try {
      final result = await processRunner.run(
        path,
        type == ComponentType.ffmpeg ? const ['-version'] : const ['--version'],
      );
      if (result.exitCode != 0) return null;
      final firstLine = result.stdout
          .toString()
          .trim()
          .split('\n')
          .first
          .trim();
      if (type == ComponentType.ffmpeg) {
        final raw =
            RegExp(r'version\s+([^\s]+)').firstMatch(firstLine)?.group(1) ??
            firstLine;
        if (raw.startsWith('N-')) return 'Nightly $raw';
        final semantic = RegExp(r'\d+\.\d+(?:\.\d+)?').firstMatch(raw);
        return semantic?.group(0) ?? raw;
      }
      if (type == ComponentType.deno) {
        return RegExp(r'deno\s+([^\s]+)').firstMatch(firstLine)?.group(1) ??
            firstLine;
      }
      return RegExp(r'\d{4}\.\d{2}\.\d{2}(?:\.\d+)?')
              .firstMatch(firstLine)
              ?.group(0) ??
          firstLine;
    } catch (error, stackTrace) {
      AppDiagnostics.record(
        'components.live_version_read_failed',
        error: error,
        stackTrace: stackTrace,
        data: {'component': type.name},
      );
      return null;
    }
  }

  void _ensureComponentsIdle() {
    final runner = processRunner;
    if (runner is TrackingProcessRunner &&
        runner.hasActiveProcessesUnder(basePath)) {
      throw ComponentValidationException(
        'Hay una descarga o herramienta multimedia en ejecución. Termínala antes de actualizar motores.',
      );
    }
  }

  Future<void> _promoteNewToCurrent(ComponentType type, Directory next) async {
    _ensureComponentsIdle();
    final root = Directory(p.join(basePath, _getFolderName(type)));
    final current = Directory(p.join(root.path, 'current'));
    final previous = Directory(p.join(root.path, 'previous'));
    final journal = File(p.join(root.path, 'transaction.json'));
    await journal.writeAsString(
      jsonEncode({
        'operation': 'install',
        'startedAt': DateTime.now().toIso8601String(),
      }),
      flush: true,
    );
    var movedCurrent = false;
    try {
      if (await current.exists()) {
        if (await previous.exists()) await previous.delete(recursive: true);
        await current.rename(previous.path);
        movedCurrent = true;
      }
      await next.rename(current.path);
      if (await journal.exists()) await journal.delete();
    } catch (error) {
      if (movedCurrent && await previous.exists() && !await current.exists()) {
        await previous.rename(current.path);
      }
      throw ComponentValidationException(
        'No se pudo finalizar la actualización: $error',
      );
    }
  }

  Future<bool> restorePrevious(ComponentType type) => _withLock(type, () async {
    await _recoverInterruptedInstallation(type);
    _ensureComponentsIdle();
    final root = Directory(p.join(basePath, _getFolderName(type)));
    final current = Directory(p.join(root.path, 'current'));
    final previous = Directory(p.join(root.path, 'previous'));
    final rollback = Directory(p.join(root.path, 'rollback'));
    if (!await _slotLooksComplete(type, previous)) return false;
    final journal = File(p.join(root.path, 'transaction.json'));
    await journal.writeAsString(
      jsonEncode({
        'operation': 'rollback',
        'startedAt': DateTime.now().toIso8601String(),
      }),
      flush: true,
    );
    try {
      if (await rollback.exists()) await rollback.delete(recursive: true);
      await current.rename(rollback.path);
      await previous.rename(current.path);
      await rollback.rename(previous.path);
      await journal.delete();
      return true;
    } catch (error) {
      await _recoverInterruptedInstallation(type);
      throw ComponentValidationException(
        'No se pudo restaurar la versión anterior: $error',
      );
    }
  });

  Future<ComponentInstallationMetadata?> getInstallationMetadata(
    ComponentType type, {
    String slot = 'current',
  }) async {
    final file = File(
      p.join(getComponentDirectory(type, slot: slot), 'version.json'),
    );
    if (!await file.exists()) return null;
    try {
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is Map<String, dynamic>) {
        return ComponentInstallationMetadata.fromJson(decoded);
      }
    } catch (error, stackTrace) {
      AppDiagnostics.record(
        'components.metadata_read_failed',
        error: error,
        stackTrace: stackTrace,
        data: {'component': type.name},
      );
    }
    return null;
  }

  Future<List<ComponentType>> checkMissingRequirements(
    Set<CapabilityRequirement> requirements,
  ) async {
    final missing = <ComponentType>[];
    if (requirements.contains(CapabilityRequirement.downloadEngine) &&
        !await isComponentInstalled(ComponentType.ytDlp)) {
      missing.add(ComponentType.ytDlp);
    }
    if (requirements.contains(CapabilityRequirement.mediaTools) &&
        !await isComponentInstalled(ComponentType.ffmpeg)) {
      missing.add(ComponentType.ffmpeg);
    }
    if (requirements.contains(CapabilityRequirement.webCompatibility) &&
        !await isComponentInstalled(ComponentType.deno)) {
      missing.add(ComponentType.deno);
    }
    return missing;
  }

  Future<String?> getInstalledVersion(ComponentType type) async {
    if (!await isComponentInstalled(type)) return null;
    final stored = await getInstallationMetadata(type);
    final storedVersion = stored?.binaryVersion;
    final needsLegacyMigration =
        stored != null &&
        (stored.sourceReleaseTag == null || stored.releaseChannel == null);
    if (needsLegacyMigration) {
      final live = await _detectBinaryVersion(type, getExecutablePath(type));
      if (live != null && live.isNotEmpty) {
        final releaseChannel = switch (type) {
          ComponentType.ytDlp =>
            live.split('.').length > 3 ? 'nightly' : 'stable',
          ComponentType.ffmpeg =>
            live.startsWith('Nightly ') ? 'legacy auto-build' : 'stable',
          ComponentType.deno => 'stable',
        };
        final repaired = ComponentInstallationMetadata(
          binaryVersion: live,
          sourceReleaseTag: live,
          releaseChannel: releaseChannel,
          assetName: stored.assetName,
          sha256: stored.sha256,
          installedAt: stored.installedAt,
        );
        try {
          await File(p.join(getComponentDirectory(type), 'version.json'))
              .writeAsString(jsonEncode(repaired.toJson()), flush: true);
        } catch (error, stackTrace) {
          AppDiagnostics.record(
            'components.metadata_repair_write_failed',
            error: error,
            stackTrace: stackTrace,
            data: {'component': type.name},
          );
          // The live version remains authoritative for this session. A
          // read-only installation must not prevent AirDown from starting.
        }
        return live;
      }
    }
    if (storedVersion != null && storedVersion.isNotEmpty) {
      return storedVersion;
    }
    final live = await _detectBinaryVersion(type, getExecutablePath(type));
    if (live != null && live.isNotEmpty) return live;
    return null;
  }
}
