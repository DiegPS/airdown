import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:path/path.dart' as p;
import 'package:airdown/core/components/component_manager.dart';
import 'package:airdown/core/components/component_models.dart';
import 'package:airdown/core/components/process_runner.dart';

class MockProcessRunner extends Mock implements ProcessRunner {}

void main() {
  late Directory tempDir;
  late MockProcessRunner mockProcessRunner;
  late ComponentManager componentManager;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('airdown_comp_test_');
    mockProcessRunner = MockProcessRunner();
    componentManager = ComponentManager(
      basePath: tempDir.path,
      processRunner: mockProcessRunner,
    );
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('ComponentManager - Structure and Paths', () {
    test('returns correct paths for components', () {
      final ytDlpPath = componentManager.getExecutablePath(ComponentType.ytDlp);
      expect(
        ytDlpPath,
        equals(p.join(tempDir.path, 'yt-dlp', 'current', 'yt-dlp.exe')),
      );

      final ffmpegPath = componentManager.getExecutablePath(
        ComponentType.ffmpeg,
        binaryName: 'ffmpeg.exe',
      );
      expect(
        ffmpegPath,
        equals(p.join(tempDir.path, 'ffmpeg', 'current', 'ffmpeg.exe')),
      );

      final ffprobePath = componentManager.getExecutablePath(
        ComponentType.ffmpeg,
        binaryName: 'ffprobe.exe',
      );
      expect(
        ffprobePath,
        equals(p.join(tempDir.path, 'ffmpeg', 'current', 'ffprobe.exe')),
      );

      final denoPath = componentManager.getExecutablePath(ComponentType.deno);
      expect(
        denoPath,
        equals(p.join(tempDir.path, 'deno', 'current', 'deno.exe')),
      );
    });

    test(
      'correctly reports component as not installed when directory is empty',
      () async {
        expect(
          await componentManager.isComponentInstalled(ComponentType.ytDlp),
          isFalse,
        );
        expect(
          await componentManager.isComponentInstalled(ComponentType.ffmpeg),
          isFalse,
        );
        expect(
          await componentManager.isComponentInstalled(ComponentType.deno),
          isFalse,
        );
      },
    );
  });

  group('ComponentManager - Atomic Installation & Verification', () {
    test(
      'reads the stored version without launching an installed binary',
      () async {
        final current = Directory(
          componentManager.getComponentDirectory(ComponentType.ytDlp),
        );
        await current.create(recursive: true);
        await File(p.join(current.path, 'yt-dlp.exe')).writeAsString('binary');
        await File(p.join(current.path, 'version.json')).writeAsString(
          jsonEncode(
            ComponentInstallationMetadata(
              binaryVersion: '2026.08.26',
              sourceReleaseTag: '2026.08.26',
              releaseChannel: 'stable',
              installedAt: DateTime(2026, 8, 26),
            ).toJson(),
          ),
        );

        expect(
          await componentManager.getInstalledVersion(ComponentType.ytDlp),
          '2026.08.26',
        );
        verifyNever(() => mockProcessRunner.run(any(), any()));
      },
    );

    test('repairs legacy metadata from the real binary version once', () async {
      final current = Directory(
        componentManager.getComponentDirectory(ComponentType.ytDlp),
      );
      await current.create(recursive: true);
      await File(p.join(current.path, 'yt-dlp.exe')).writeAsString('binary');
      await File(p.join(current.path, 'version.json')).writeAsString(
        jsonEncode({
          'version': '2026.08.26',
          'installedAt': '2026-08-26T03:54:13.520629',
        }),
      );
      when(() => mockProcessRunner.run(any(), const ['--version']))
          .thenAnswer((_) async => ProcessResult(1234, 0, '2026.08.19', ''));

      expect(
        await componentManager.getInstalledVersion(ComponentType.ytDlp),
        '2026.08.19',
      );
      final metadata = await componentManager.getInstallationMetadata(
        ComponentType.ytDlp,
      );
      expect(metadata?.binaryVersion, '2026.08.19');
      expect(metadata?.sourceReleaseTag, '2026.08.19');
      expect(metadata?.releaseChannel, 'stable');
    });

    test('successfully installs single file component with valid sha256 and test execution', () async {
      final fakeBinaryBytes = utf8.encode('mock_executable_binary_content');
      final expectedSha = sha256.convert(fakeBinaryBytes).toString();

      when(() => mockProcessRunner.run(any(), any(that: contains('--version'))))
          .thenAnswer(
            (_) async => ProcessResult(1234, 0, 'yt-dlp 2026.08.26', ''),
          );

      final result = await componentManager.installSingleFileComponent(
        type: ComponentType.ytDlp,
        binaryName: 'yt-dlp.exe',
        bytes: fakeBinaryBytes,
        expectedSha256: expectedSha,
        version: '2026.08.26',
      );

      expect(result.success, isTrue);
      expect(result.version, equals('2026.08.26'));
      expect(
        await componentManager.isComponentInstalled(ComponentType.ytDlp),
        isTrue,
      );

      final installedFile = File(
        componentManager.getExecutablePath(ComponentType.ytDlp),
      );
      expect(await installedFile.exists(), isTrue);
      expect(
        await installedFile.readAsString(),
        equals('mock_executable_binary_content'),
      );
    });

    test('successfully installs ZIP archive component (FFmpeg with ffmpeg.exe & ffprobe.exe)', () async {
      // Create a mock zip archive in memory
      final archive = Archive();
      archive.addFile(
        ArchiveFile(
          'ffmpeg-master/bin/ffmpeg.exe',
          15,
          utf8.encode('ffmpeg_bin_data'),
        ),
      );
      archive.addFile(
        ArchiveFile(
          'ffmpeg-master/bin/ffprobe.exe',
          16,
          utf8.encode('ffprobe_bin_data'),
        ),
      );
      final zipEncoder = ZipEncoder();
      final zipBytes = zipEncoder.encode(archive);
      final expectedSha = sha256.convert(zipBytes).toString();

      when(() => mockProcessRunner.run(any(), any(that: contains('-version'))))
          .thenAnswer(
            (_) async => ProcessResult(1234, 0, 'ffmpeg version 7.1', ''),
          );

      final result = await componentManager.installArchiveComponent(
        type: ComponentType.ffmpeg,
        zipBytes: zipBytes,
        expectedSha256: expectedSha,
        version: '7.1',
      );

      expect(result.success, isTrue);
      expect(result.version, equals('7.1'));
      expect(
        await componentManager.isComponentInstalled(ComponentType.ffmpeg),
        isTrue,
      );

      final ffmpegFile = File(
        componentManager.getExecutablePath(ComponentType.ffmpeg),
      );
      final ffprobeFile = File(
        componentManager.getExecutablePath(
          ComponentType.ffmpeg,
          binaryName: 'ffprobe.exe',
        ),
      );
      expect(await ffmpegFile.exists(), isTrue);
      expect(await ffprobeFile.exists(), isTrue);
      expect(await ffmpegFile.readAsString(), equals('ffmpeg_bin_data'));
      expect(await ffprobeFile.readAsString(), equals('ffprobe_bin_data'));
    });

    test('fails installation when SHA-256 hash mismatch and leaves current untouched', () async {
      final fakeBinaryBytes = utf8.encode('compromised_or_corrupted_data');
      const wrongSha =
          'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855';

      expect(
        () async => await componentManager.installSingleFileComponent(
          type: ComponentType.ytDlp,
          binaryName: 'yt-dlp.exe',
          bytes: fakeBinaryBytes,
          expectedSha256: wrongSha,
          version: '2026.08.26',
        ),
        throwsA(isA<ComponentHashMismatchException>()),
      );

      expect(
        await componentManager.isComponentInstalled(ComponentType.ytDlp),
        isFalse,
      );
    });

    test(
      'rolls back to previous version if execution validation fails on update',
      () async {
        // 1. Initial successful install (v1)
        final v1Bytes = utf8.encode('v1_binary');
        final v1Sha = sha256.convert(v1Bytes).toString();

        when(
          () => mockProcessRunner.run(any(), any(that: contains('--version'))),
        ).thenAnswer((_) async => ProcessResult(1, 0, 'yt-dlp 2026.01.01', ''));

        await componentManager.installSingleFileComponent(
          type: ComponentType.ytDlp,
          binaryName: 'yt-dlp.exe',
          bytes: v1Bytes,
          expectedSha256: v1Sha,
          version: '2026.01.01',
        );

        expect(
          await File(componentManager.getExecutablePath(ComponentType.ytDlp))
              .readAsString(),
          equals('v1_binary'),
        );

        // 2. Attempt update (v2) where binary execution test fails (e.g. exit code != 0 or crash)
        final v2Bytes = utf8.encode('v2_corrupted_binary');
        final v2Sha = sha256.convert(v2Bytes).toString();

        when(
          () => mockProcessRunner.run(
            any(that: contains('new')),
            any(that: contains('--version')),
          ),
        ).thenAnswer(
          (_) async => ProcessResult(
            2,
            1,
            '',
            'DLL missing error: MSVCR120.dll not found',
          ),
        );

        expect(
          () async => await componentManager.installSingleFileComponent(
            type: ComponentType.ytDlp,
            binaryName: 'yt-dlp.exe',
            bytes: v2Bytes,
            expectedSha256: v2Sha,
            version: '2026.08.26',
          ),
          throwsA(isA<ComponentValidationException>()),
        );

        // Verify rollback occurred: current still exists and is v1
        final currentFile = File(
          componentManager.getExecutablePath(ComponentType.ytDlp),
        );
        expect(await currentFile.exists(), isTrue);
        expect(await currentFile.readAsString(), equals('v1_binary'));
      },
    );

    test(
      'stores canonical release metadata and restores previous version',
      () async {
        when(() => mockProcessRunner.run(any(), any())).thenAnswer((
          invocation,
        ) async {
          final binaryPath = invocation.positionalArguments.first as String;
          final contents = await File(binaryPath).readAsString();
          final version = contents == 'v1_binary' ? '2026.01.01' : '2026.08.19';
          return ProcessResult(1, 0, version, '');
        });

        Future<void> install(String contents, String tag) async {
          final bytes = utf8.encode(contents);
          await componentManager.installSingleFileComponent(
            type: ComponentType.ytDlp,
            binaryName: 'yt-dlp.exe',
            bytes: bytes,
            expectedSha256: sha256.convert(bytes).toString(),
            version: tag,
            sourceReleaseTag: tag,
            releaseChannel: 'stable',
            assetName: 'yt-dlp.exe',
          );
        }

        await install('v1_binary', '2026.01.01');
        await install('v2_binary', '2026.08.19');

        final metadata = await componentManager.getInstallationMetadata(
          ComponentType.ytDlp,
        );
        expect(metadata?.binaryVersion, '2026.08.19');
        expect(metadata?.sourceReleaseTag, '2026.08.19');
        expect(metadata?.releaseChannel, 'stable');
        expect(
          await componentManager.hasPreviousVersion(ComponentType.ytDlp),
          isTrue,
        );

        expect(
          await componentManager.restorePrevious(ComponentType.ytDlp),
          isTrue,
        );
        expect(
          await File(componentManager.getExecutablePath(ComponentType.ytDlp))
              .readAsString(),
          'v1_binary',
        );
        expect(
          (await componentManager.getInstallationMetadata(ComponentType.ytDlp))
              ?.sourceReleaseTag,
          '2026.01.01',
        );
      },
    );

    test(
      'recovers a validated update interrupted between directory swaps',
      () async {
        final root = Directory(p.join(tempDir.path, 'deno'));
        final next = Directory(p.join(root.path, 'new'));
        final previous = Directory(p.join(root.path, 'previous'));
        await next.create(recursive: true);
        await previous.create(recursive: true);
        await File(p.join(next.path, 'deno.exe')).writeAsString('new_deno');
        await File(p.join(previous.path, 'deno.exe')).writeAsString('old_deno');
        final metadata = ComponentInstallationMetadata(
          binaryVersion: '2.9.5',
          sourceReleaseTag: 'v2.9.5',
          releaseChannel: 'stable',
          installedAt: DateTime(2026, 8, 26),
        );
        await File(p.join(next.path, 'version.json'))
            .writeAsString(jsonEncode(metadata.toJson()));
        await File(p.join(previous.path, 'version.json'))
            .writeAsString(jsonEncode(metadata.toJson()));
        await File(p.join(root.path, 'transaction.json'))
            .writeAsString('{"operation":"install"}');

        await componentManager.recoverInterruptedInstallations();

        expect(
          await File(componentManager.getExecutablePath(ComponentType.deno))
              .readAsString(),
          'new_deno',
        );
        expect(
          await File(p.join(root.path, 'transaction.json')).exists(),
          isFalse,
        );
      },
    );
  });

  group('ComponentManager - Capability Requirements Detection', () {
    test(
      'identifies missing components based on capabilities needed',
      () async {
        final missingForMuxing = await componentManager
            .checkMissingRequirements({
              CapabilityRequirement.downloadEngine,
              CapabilityRequirement.mediaTools,
            });

        expect(
          missingForMuxing,
          containsAll([ComponentType.ytDlp, ComponentType.ffmpeg]),
        );

        // Install yt-dlp
        final bytes = utf8.encode('mock_yt_dlp');
        final sha = sha256.convert(bytes).toString();
        when(() => mockProcessRunner.run(any(), any()))
            .thenAnswer((_) async => ProcessResult(1, 0, 'ok', ''));
        await componentManager.installSingleFileComponent(
          type: ComponentType.ytDlp,
          binaryName: 'yt-dlp.exe',
          bytes: bytes,
          expectedSha256: sha,
          version: '1.0',
        );

        final missingNow = await componentManager.checkMissingRequirements({
          CapabilityRequirement.downloadEngine,
          CapabilityRequirement.mediaTools,
        });

        expect(missingNow, equals([ComponentType.ffmpeg]));
      },
    );
  });
}
