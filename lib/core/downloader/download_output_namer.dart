import 'dart:io';

import 'package:path/path.dart' as p;

import 'preset_engine.dart';

class DownloadOutputNamer {
  const DownloadOutputNamer();

  String sanitizeFileName(String name) {
    var sanitized = name
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .replaceAll(RegExp(r'[ .]+$'), '');
    if (sanitized.isEmpty) sanitized = 'media';

    const reserved = {
      'CON',
      'PRN',
      'AUX',
      'NUL',
      'COM1',
      'COM2',
      'COM3',
      'COM4',
      'COM5',
      'COM6',
      'COM7',
      'COM8',
      'COM9',
      'LPT1',
      'LPT2',
      'LPT3',
      'LPT4',
      'LPT5',
      'LPT6',
      'LPT7',
      'LPT8',
      'LPT9',
    };
    if (reserved.contains(sanitized.toUpperCase())) sanitized = '_$sanitized';
    if (sanitized.length > 120) {
      sanitized = sanitized.substring(0, 120).replaceAll(RegExp(r'[ .]+$'), '');
    }
    return sanitized;
  }

  String nextOutputPath({
    required String directory,
    required String baseName,
    required Preset preset,
    required bool audioMultiStreams,
    Iterable<String> reservedPaths = const [],
  }) {
    final extension = audioMultiStreams ? 'mkv' : preset.containerExtension;
    final reserved = reservedPaths.map((path) => path.toLowerCase()).toSet();
    var candidateBase = baseName;
    for (var suffix = 1; ; suffix++) {
      final template = p.join(directory, '$candidateBase.%(ext)s');
      final directoryHandle = Directory(directory);
      final exists =
          directoryHandle.existsSync() &&
          (preset.preserveOriginalExtension
              ? directoryHandle.listSync().whereType<File>().any(
                  (file) =>
                      p.basenameWithoutExtension(file.path).toLowerCase() ==
                      candidateBase.toLowerCase(),
                )
              : File(p.join(directory, '$candidateBase.$extension'))
                    .existsSync());
      if (!reserved.contains(template.toLowerCase()) && !exists) {
        return template;
      }
      candidateBase = '$baseName (${suffix + 1})';
    }
  }
}
