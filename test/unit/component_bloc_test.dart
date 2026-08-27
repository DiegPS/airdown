import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:airdown/core/components/component_downloader.dart';
import 'package:airdown/core/components/component_manager.dart';
import 'package:airdown/core/components/component_models.dart';
import 'package:airdown/state/component_cubit.dart';

class MockComponentManager extends Mock implements ComponentManager {}

class MockComponentDownloader extends Mock implements ComponentDownloader {}

void main() {
  late MockComponentManager mockManager;
  late MockComponentDownloader mockDownloader;
  late ComponentCubit componentCubit;

  setUpAll(() {
    registerFallbackValue(ComponentType.ytDlp);
  });

  setUp(() {
    mockManager = MockComponentManager();
    mockDownloader = MockComponentDownloader();
    componentCubit = ComponentCubit(
      componentManager: mockManager,
      componentDownloader: mockDownloader,
    );
    when(() => mockManager.recoverInterruptedInstallations())
        .thenAnswer((_) async {});
    when(() => mockManager.getInstallationMetadata(any()))
        .thenAnswer((_) async => null);
    when(() => mockManager.hasPreviousVersion(any()))
        .thenAnswer((_) async => false);
  });

  tearDown(() {
    componentCubit.close();
  });

  group('ComponentCubit', () {
    test('initial state has all components marked as not installed', () {
      expect(
        componentCubit.state.components[ComponentType.ytDlp]?.isInstalled,
        isFalse,
      );
      expect(
        componentCubit.state.components[ComponentType.ffmpeg]?.isInstalled,
        isFalse,
      );
      expect(
        componentCubit.state.components[ComponentType.deno]?.isInstalled,
        isFalse,
      );
    });

    test('shutdown preparation closes active component networking', () async {
      final pendingDownload = Completer<void>();
      when(
        () => mockDownloader.downloadAndInstall(
          type: ComponentType.ytDlp,
          preloadedBytes: any(named: 'preloadedBytes'),
          onProgress: any(named: 'onProgress'),
        ),
      ).thenAnswer((_) => pendingDownload.future);

      final installation = componentCubit.installComponent(ComponentType.ytDlp);
      await Future<void>.delayed(Duration.zero);
      expect(componentCubit.state.hasActiveOperation, isTrue);

      await componentCubit.prepareForShutdown(graceful: false);
      verify(() => mockDownloader.close()).called(1);

      pendingDownload.completeError(StateError('shutdown'));
      expect(await installation, isFalse);
    });

    test('loadComponents updates status based on manager responses', () async {
      when(() => mockManager.isComponentInstalled(ComponentType.ytDlp))
          .thenAnswer((_) async => true);
      when(() => mockManager.getInstalledVersion(ComponentType.ytDlp))
          .thenAnswer((_) async => '2026.08.26');
      when(() => mockManager.getExecutablePath(ComponentType.ytDlp))
          .thenReturn('C:/AirDown/yt-dlp.exe');
      when(() => mockManager.isComponentInstalled(ComponentType.ffmpeg))
          .thenAnswer((_) async => false);
      when(() => mockManager.getInstalledVersion(ComponentType.ffmpeg))
          .thenAnswer((_) async => null);
      when(() => mockManager.isComponentInstalled(ComponentType.deno))
          .thenAnswer((_) async => false);
      when(() => mockManager.getInstalledVersion(ComponentType.deno))
          .thenAnswer((_) async => null);

      await componentCubit.loadComponents();

      final ytInfo = componentCubit.state.components[ComponentType.ytDlp];
      expect(ytInfo?.isInstalled, isTrue);
      expect(ytInfo?.version, equals('2026.08.26'));

      final ffmpegInfo = componentCubit.state.components[ComponentType.ffmpeg];
      expect(ffmpegInfo?.isInstalled, isFalse);
    });

    test(
      'installComponent triggers download and transitions to installed state',
      () async {
        when(
          () => mockDownloader.downloadAndInstall(
            type: ComponentType.ffmpeg,
            preloadedBytes: any(named: 'preloadedBytes'),
            onProgress: any(named: 'onProgress'),
          ),
        ).thenAnswer((_) async {});

        when(() => mockManager.isComponentInstalled(ComponentType.ffmpeg))
            .thenAnswer((_) async => true);
        when(() => mockManager.getInstalledVersion(ComponentType.ffmpeg))
            .thenAnswer((_) async => '7.1');
        when(() => mockManager.getExecutablePath(ComponentType.ffmpeg))
            .thenReturn('C:/AirDown/ffmpeg.exe');
        when(() => mockManager.isComponentInstalled(ComponentType.ytDlp))
            .thenAnswer((_) async => false);
        when(() => mockManager.getInstalledVersion(ComponentType.ytDlp))
            .thenAnswer((_) async => null);
        when(() => mockManager.isComponentInstalled(ComponentType.deno))
            .thenAnswer((_) async => false);
        when(() => mockManager.getInstalledVersion(ComponentType.deno))
            .thenAnswer((_) async => null);

        await componentCubit.installComponent(ComponentType.ffmpeg);

        final ffmpegInfo =
            componentCubit.state.components[ComponentType.ffmpeg];
        expect(ffmpegInfo?.isInstalled, isTrue);
        expect(ffmpegInfo?.version, equals('7.1'));
        expect(componentCubit.state.downloadingType, isNull);
      },
    );

    test(
      'installComponent returns false and exposes the installation error',
      () async {
        when(
          () => mockDownloader.downloadAndInstall(
            type: ComponentType.ytDlp,
            preloadedBytes: any(named: 'preloadedBytes'),
            onProgress: any(named: 'onProgress'),
          ),
        ).thenThrow(Exception('network failure'));

        final installed = await componentCubit.installComponent(
          ComponentType.ytDlp,
        );

        expect(installed, isFalse);
        expect(componentCubit.state.errorCode, 'installFailed');
        expect(componentCubit.state.downloadingType, isNull);
      },
    );

    test(
      'offers one migration from a master auto-build to stable FFmpeg',
      () async {
        when(() => mockManager.isComponentInstalled(ComponentType.ytDlp))
            .thenAnswer((_) async => false);
        when(() => mockManager.getInstalledVersion(ComponentType.ytDlp))
            .thenAnswer((_) async => null);
        when(() => mockManager.isComponentInstalled(ComponentType.deno))
            .thenAnswer((_) async => false);
        when(() => mockManager.getInstalledVersion(ComponentType.deno))
            .thenAnswer((_) async => null);
        when(() => mockManager.isComponentInstalled(ComponentType.ffmpeg))
            .thenAnswer((_) async => true);
        when(() => mockManager.getInstalledVersion(ComponentType.ffmpeg))
            .thenAnswer((_) async => 'Nightly N-126264-g007cd1fd43-20260825');
        when(() => mockManager.getExecutablePath(ComponentType.ffmpeg))
            .thenReturn('C:/AirDown/ffmpeg.exe');
        when(() => mockManager.getInstallationMetadata(ComponentType.ffmpeg))
            .thenAnswer(
              (_) async => ComponentInstallationMetadata(
                binaryVersion: 'Nightly N-126264-g007cd1fd43-20260825',
                sourceReleaseTag: 'autobuild-2026-08-26-13-06',
                releaseChannel: 'master auto-build',
                installedAt: DateTime(2026, 8, 26),
              ),
            );
        when(() => mockDownloader.fetchLatestVersion(ComponentType.ffmpeg))
            .thenAnswer((_) async => '9.0.1');
        when(() => mockDownloader.fetchLatestVersion(ComponentType.ytDlp))
            .thenAnswer((_) async => '2026.08.19');
        when(() => mockDownloader.fetchLatestVersion(ComponentType.deno))
            .thenAnswer((_) async => 'v2.9.5');

        await componentCubit.loadComponents();
        await componentCubit.checkForUpdates();

        final ffmpeg = componentCubit.state.components[ComponentType.ffmpeg]!;
        expect(ffmpeg.version, startsWith('Nightly N-126264'));
        expect(ffmpeg.latestVersion, '9.0.1');
        expect(ffmpeg.updateAvailable, isTrue);
      },
    );

    test('does not offer daily updates for the same stable FFmpeg', () async {
      when(() => mockManager.isComponentInstalled(ComponentType.ytDlp))
          .thenAnswer((_) async => false);
      when(() => mockManager.getInstalledVersion(ComponentType.ytDlp))
          .thenAnswer((_) async => null);
      when(() => mockManager.isComponentInstalled(ComponentType.deno))
          .thenAnswer((_) async => false);
      when(() => mockManager.getInstalledVersion(ComponentType.deno))
          .thenAnswer((_) async => null);
      when(() => mockManager.isComponentInstalled(ComponentType.ffmpeg))
          .thenAnswer((_) async => true);
      when(() => mockManager.getInstalledVersion(ComponentType.ffmpeg))
          .thenAnswer((_) async => '9.0.1');
      when(() => mockManager.getExecutablePath(ComponentType.ffmpeg))
          .thenReturn('C:/AirDown/ffmpeg.exe');
      when(() => mockManager.getInstallationMetadata(ComponentType.ffmpeg))
          .thenAnswer(
            (_) async => ComponentInstallationMetadata(
              binaryVersion: '9.0.1',
              sourceReleaseTag: '9.0.1',
              releaseChannel: 'stable',
              installedAt: DateTime(2026, 8, 26),
            ),
          );
      when(() => mockDownloader.fetchLatestVersion(ComponentType.ffmpeg))
          .thenAnswer((_) async => '9.0.1');
      when(() => mockDownloader.fetchLatestVersion(ComponentType.ytDlp))
          .thenAnswer((_) async => '2026.08.19');
      when(() => mockDownloader.fetchLatestVersion(ComponentType.deno))
          .thenAnswer((_) async => 'v2.9.5');

      await componentCubit.loadComponents();
      await componentCubit.checkForUpdates();

      final ffmpeg = componentCubit.state.components[ComponentType.ffmpeg]!;
      expect(ffmpeg.latestVersion, '9.0.1');
      expect(ffmpeg.updateAvailable, isFalse);
    });

    test('does not offer an older yt-dlp release as an update', () async {
      when(() => mockManager.isComponentInstalled(ComponentType.ffmpeg))
          .thenAnswer((_) async => false);
      when(() => mockManager.getInstalledVersion(ComponentType.ffmpeg))
          .thenAnswer((_) async => null);
      when(() => mockManager.isComponentInstalled(ComponentType.deno))
          .thenAnswer((_) async => false);
      when(() => mockManager.getInstalledVersion(ComponentType.deno))
          .thenAnswer((_) async => null);
      when(() => mockManager.isComponentInstalled(ComponentType.ytDlp))
          .thenAnswer((_) async => true);
      when(() => mockManager.getInstalledVersion(ComponentType.ytDlp))
          .thenAnswer((_) async => '2026.08.26');
      when(() => mockManager.getExecutablePath(ComponentType.ytDlp))
          .thenReturn('C:/AirDown/yt-dlp.exe');
      when(() => mockManager.getInstallationMetadata(ComponentType.ytDlp))
          .thenAnswer(
            (_) async => ComponentInstallationMetadata(
              binaryVersion: '2026.08.26',
              sourceReleaseTag: '2026.08.26',
              releaseChannel: 'stable',
              installedAt: DateTime(2026, 8, 26),
            ),
          );
      when(() => mockDownloader.fetchLatestVersion(ComponentType.ytDlp))
          .thenAnswer((_) async => '2026.08.19');
      when(() => mockDownloader.fetchLatestVersion(ComponentType.ffmpeg))
          .thenAnswer((_) async => '9.0.1');
      when(() => mockDownloader.fetchLatestVersion(ComponentType.deno))
          .thenAnswer((_) async => 'v2.9.5');

      await componentCubit.loadComponents();
      await componentCubit.checkForUpdates();

      final ytDlp = componentCubit.state.components[ComponentType.ytDlp]!;
      expect(ytDlp.latestVersion, '2026.08.19');
      expect(ytDlp.updateAvailable, isFalse);
    });

    test(
      'keeps successful update checks when another official source fails',
      () async {
        when(() => mockDownloader.fetchLatestVersion(ComponentType.ytDlp))
            .thenAnswer((_) async => '2026.08.19');
        when(() => mockDownloader.fetchLatestVersion(ComponentType.ffmpeg))
            .thenThrow(Exception('rate limited'));
        when(() => mockDownloader.fetchLatestVersion(ComponentType.deno))
            .thenAnswer((_) async => 'v2.9.5');

        await componentCubit.checkForUpdates();

        expect(
          componentCubit.state.components[ComponentType.ytDlp]?.latestVersion,
          '2026.08.19',
        );
        expect(
          componentCubit.state.components[ComponentType.deno]?.latestVersion,
          'v2.9.5',
        );
        expect(componentCubit.state.errorCode, 'updateFailed');
      },
    );
  });
}
