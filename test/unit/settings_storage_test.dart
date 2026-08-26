import 'dart:io';

import 'package:airdown/core/downloader/download_queue_service.dart';
import 'package:airdown/core/settings/settings_storage.dart';
import 'package:airdown/state/settings_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockDownloadQueueService extends Mock implements DownloadQueueService {}

void main() {
  late Directory tempDirectory;
  late SettingsStorage storage;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp('airdown_settings_');
    storage = SettingsStorage(storageDirectoryPath: tempDirectory.path);
  });

  tearDown(() async {
    if (await tempDirectory.exists()) {
      await tempDirectory.delete(recursive: true);
    }
  });

  test('defaults to Spanish and the system theme', () {
    const state = SettingsState(downloadDirectory: 'C:/Downloads');

    expect(state.language, AppLanguage.es);
    expect(state.themePreference, AppThemePreference.system);
  });

  test('persists settings and restores them on the next cubit', () async {
    final queue = MockDownloadQueueService();
    when(() => queue.setMaxConcurrentDownloads(any())).thenReturn(null);
    final writer = SettingsCubit(
      initialDownloadDir: 'C:/Initial',
      queueService: queue,
      storage: storage,
    );

    writer.setDownloadDirectory('D:/Media');
    writer.setMaxConcurrentDownloads(5);
    writer.setTurboFragments(8);
    writer.setThemePreference(AppThemePreference.light);
    writer.setLanguage(AppLanguage.en);
    await writer.close();

    final reader = SettingsCubit(
      initialDownloadDir: 'C:/Fallback',
      queueService: queue,
      storage: storage,
    );
    await reader.load();

    expect(reader.state.downloadDirectory, 'D:/Media');
    expect(reader.state.maxConcurrentDownloads, 5);
    expect(reader.state.turboFragments, 8);
    expect(reader.state.themePreference, AppThemePreference.light);
    expect(reader.state.language, AppLanguage.en);
    verify(() => queue.setMaxConcurrentDownloads(5))
        .called(greaterThanOrEqualTo(1));
    await reader.close();
  });

  test(
    'recovers settings from the backup when the primary file is corrupted',
    () async {
      await storage.save({
        'downloadDirectory': 'C:/First',
        'maxConcurrentDownloads': 2,
      });
      await storage.save({
        'downloadDirectory': 'C:/Second',
        'maxConcurrentDownloads': 4,
      });
      await File('${tempDirectory.path}/settings.json')
          .writeAsString('{broken');

      final recovered = await storage.load();

      expect(recovered?['downloadDirectory'], 'C:/First');
      expect(recovered?['maxConcurrentDownloads'], 2);
    },
  );
}
