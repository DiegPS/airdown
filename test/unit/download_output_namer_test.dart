import 'dart:io';

import 'package:airdown/core/downloader/download_output_namer.dart';
import 'package:airdown/core/downloader/preset_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  const namer = DownloadOutputNamer();

  test('sanitizes Windows reserved names and unsafe characters', () {
    expect(namer.sanitizeFileName('CON'), '_CON');
    expect(namer.sanitizeFileName('video: demo?.mp4'), 'video_ demo_.mp4');
  });

  test(
    'uses an extension template and avoids existing output collisions',
    () async {
      final directory = await Directory.systemTemp.createTemp('airdown_namer_');
      addTearDown(() => directory.delete(recursive: true));
      await File(p.join(directory.path, 'Video.mp4')).writeAsString('existing');

      final path = namer.nextOutputPath(
        directory: directory.path,
        baseName: 'Video',
        preset: Preset.videoCompatibility1080p,
        audioMultiStreams: false,
      );

      expect(path, p.join(directory.path, 'Video (2).%(ext)s'));
    },
  );
}
