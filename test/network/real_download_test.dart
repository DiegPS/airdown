import 'dart:async';
import 'dart:io';

import 'package:airdown/core/components/component_downloader.dart';
import 'package:airdown/core/components/component_manager.dart';
import 'package:airdown/core/components/component_models.dart';
import 'package:airdown/core/components/process_runner.dart';
import 'package:airdown/core/downloader/download_job.dart';
import 'package:airdown/core/downloader/download_queue_service.dart';
import 'package:airdown/core/downloader/ffprobe_verifier.dart';
import 'package:airdown/core/downloader/preset_engine.dart';
import 'package:airdown/core/downloader/yt_dlp_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

// Opt-in service integration, not a simulated UI test. Never uses app data.
void main() {
  test(
    'real engines download a public sample through the queue and FFprobe',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'airdown_network_',
      );
      final runner = TrackingProcessRunner();
      final manager = ComponentManager(
        basePath: p.join(directory.path, 'components'),
        processRunner: runner,
      );
      final downloader = ComponentDownloader(componentManager: manager);
      DownloadQueueService? queue;
      YtDlpProvider? provider;
      StreamSubscription<List<DownloadJob>>? subscription;
      try {
        for (final type in [ComponentType.ytDlp, ComponentType.ffmpeg]) {
          stdout.writeln(
            'Installing ${type.name} from its published stable source',
          );
          var lastBucket = -1;
          await downloader.downloadAndInstall(
            type: type,
            onProgress: (progress, _, _) {
              final bucket = (progress * 10).floor();
              if (bucket == lastBucket) return;
              lastBucket = bucket;
              stdout.writeln('${type.name}: ${bucket * 10}%');
            },
          );
          expect(await manager.isComponentInstalled(type), isTrue);
        }
        provider = YtDlpProvider(
          ytDlpExecutablePath: manager.getExecutablePath(ComponentType.ytDlp),
          processRunner: runner,
        );
        const url =
            'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4';
        stdout.writeln('Inspecting public Flutter documentation sample');
        final info = await provider
            .fetchMediaInfo(url)
            .timeout(const Duration(minutes: 2));
        expect(info.title, isNotEmpty);
        final verifier = FfprobeVerifier(
          ffprobeExecutablePath: manager.getExecutablePath(
            ComponentType.ffmpeg,
            binaryName: 'ffprobe.exe',
          ),
          processRunner: runner,
        );
        queue = DownloadQueueService(
          extractorProvider: provider,
          ffprobeVerifier: verifier,
          processRunner: runner,
          ffmpegLocation: p.dirname(
            manager.getExecutablePath(ComponentType.ffmpeg),
          ),
          maxConcurrentDownloads: 1,
        );
        await queue.initialize();
        final job = DownloadJob(
          id: 'network-smoke',
          url: url,
          title: info.title,
          preset: Preset.videoCompatibility1080p,
          // Generic direct URLs do not advertise codecs/resolution to yt-dlp.
          // Download their original format, then measure the file with FFprobe.
          customFormatSelector: 'best',
          outputPath: p.join(directory.path, 'sample.mp4'),
          createdAt: DateTime.now(),
          embedMetadata: false,
          embedThumbnail: false,
        );
        final completed = Completer<DownloadJob>();
        final statuses = <DownloadStatus>{};
        subscription = queue.jobsStream.listen((jobs) {
          for (final update in jobs.where((item) => item.id == job.id)) {
            if (statuses.add(update.status)) {
              stdout.writeln('Queue: ${update.status.name}');
            }
            if (update.status.isFinished && !completed.isCompleted) {
              completed.complete(update);
            }
          }
        });
        queue.addJob(job);
        final result = await completed.future.timeout(
          const Duration(minutes: 3),
        );
        expect(result.status, DownloadStatus.completed, reason: result.error);
        expect(statuses, contains(DownloadStatus.verifying));
        expect(await File(result.outputPath).length(), greaterThan(0));
        final verification = await verifier.verifyFile(result.outputPath);
        expect(verification.isValid, isTrue, reason: verification.error);
        expect(verification.durationSeconds, greaterThan(0));
        expect(verification.videoCodec, isNotEmpty);
        stdout.writeln(
          'Verified actual file: ${verification.videoCodec}, ${verification.durationSeconds}s',
        );
      } finally {
        downloader.close();
        await subscription?.cancel();
        await provider?.cancelInspection();
        await queue?.shutdown(pauseJobs: false);
        await runner.terminateActiveProcesses(force: true);
        await directory.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 20)),
    skip:
        Platform.environment['AIRDOWN_NETWORK_TESTS'] != '1' ||
            !Platform.isWindows
        ? 'Manual Windows network test: set AIRDOWN_NETWORK_TESTS=1 to opt in.'
        : false,
  );
}
