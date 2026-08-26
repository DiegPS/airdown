import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../components/process_runner.dart';
import 'download_job.dart';
import 'error_interpreter.dart';
import 'extractor_provider.dart';
import 'media_info.dart';
import 'preset_engine.dart';

class YtDlpProvider implements ExtractorProvider {
  final String ytDlpExecutablePath;
  final ProcessRunner processRunner;
  final ErrorInterpreter errorInterpreter;
  final PresetEngine presetEngine;
  String? denoLocation;

  YtDlpProvider({
    required this.ytDlpExecutablePath,
    this.processRunner = const SystemProcessRunner(),
    this.errorInterpreter = const ErrorInterpreter(),
    this.presetEngine = const PresetEngine(),
    this.denoLocation,
  });

  @override
  Future<MediaInfo> fetchMediaInfo(String url) async {
    final List<String> args = [
      '--dump-single-json',
      '--flat-playlist',
      '--no-warnings',
    ];

    if (denoLocation != null &&
        denoLocation!.isNotEmpty &&
        File(denoLocation!).existsSync()) {
      args.addAll(['--js-runtimes', 'deno:$denoLocation']);
    }

    args.add(url);

    final result = await processRunner.run(ytDlpExecutablePath, args);

    if (result.exitCode != 0) {
      throw errorInterpreter.interpret(
        result.stderr.toString(),
        exitCode: result.exitCode,
      );
    }

    try {
      final data =
          jsonDecode(result.stdout.toString().trim()) as Map<String, dynamic>;
      return MediaInfo.fromJson(data);
    } catch (e) {
      if (e is DownloadException) rethrow;
      throw UnknownDownloadException(
        rawError: e.toString(),
        exitCode: 1,
        userFriendlyMessage: 'Error al interpretar los metadatos del video.',
      );
    }
  }

  @override
  Stream<DownloadJob> executeDownload(
    DownloadJob job, {
    String? ffmpegLocation,
    void Function(Process process)? onProcessStarted,
  }) async* {
    DownloadJob currentJob = job.copyWith(
      status: DownloadStatus.downloading,
      progress: 0.0,
      clearError: true,
    );
    yield currentJob;

    final actualDeno = denoLocation != null && File(denoLocation!).existsSync()
        ? denoLocation
        : null;

    final args = presetEngine.buildYtDlpArguments(
      job.preset,
      outputPath: job.outputPath,
      ffmpegLocation: ffmpegLocation,
      denoLocation: actualDeno,
      embedMetadata: job.embedMetadata,
      embedThumbnail: job.embedThumbnail,
      embedSubtitles: job.embedSubtitles,
      burnSubtitles: job.burnSubtitles,
      subtitleLanguages: job.subtitleLanguages,
      sponsorblockRemove: job.sponsorblockRemove,
      downloadSection: job.downloadSection,
      concurrentFragments: job.concurrentFragments,
      browserCookies: job.browserCookies,
      splitChapters: job.splitChapters,
      rateLimit: job.rateLimit,
      downloadArchive: job.downloadArchive,
      concatPlaylist: job.concatPlaylist,
      customFormatSelector: job.customFormatSelector,
      audioMultiStreams: job.audioMultiStreams,
      selectedAudioLanguage: job.selectedAudioLanguage,
      playlistItems: job.playlistItems,
      matchFilters: job.matchFilters,
    );

    // Append URL at end
    args.add(job.url);

    Process process;
    try {
      process = await processRunner.start(ytDlpExecutablePath, args);
      onProcessStarted?.call(process);
    } catch (e) {
      yield currentJob.copyWith(
        status: DownloadStatus.failed,
        error: 'No se pudo iniciar yt-dlp: $e',
      );
      return;
    }

    final stderrBuffer = StringBuffer();
    final stderrFuture = process.stderr
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen((line) {
          stderrBuffer.writeln(line);
        })
        .asFuture<void>();

    final stdoutLines = process.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter());

    await for (final line in stdoutLines) {
      // Check for processing keywords
      if (line.contains('[Merger]') ||
          line.contains('[ExtractAudio]') ||
          line.contains('[FixupM3u8]') ||
          line.contains('[EmbedSubtitle]') ||
          line.contains('[ThumbnailsConvertor]')) {
        currentJob = currentJob.copyWith(status: DownloadStatus.processing);
        yield currentJob;
        continue;
      }

      // Check progress format: downloaded/total|speed|eta|percent
      // e.g. 5000000/10000000|1048576|5|50.0%
      if (line.contains('|') && line.contains('/')) {
        final parts = line.trim().split('|');
        if (parts.length >= 4) {
          final byteParts = parts[0].split('/');
          final downloaded = int.tryParse(byteParts[0]);
          final total = byteParts.length > 1
              ? int.tryParse(byteParts[1])
              : null;
          final speed = double.tryParse(parts[1]);
          final eta = int.tryParse(parts[2]);
          final percentStr = parts[3].replaceAll('%', '').trim();
          final percent = double.tryParse(percentStr);

          double prog = currentJob.progress;
          if (percent != null) {
            prog = (percent / 100.0).clamp(0.0, 1.0);
          } else if (downloaded != null && total != null && total > 0) {
            prog = (downloaded / total).clamp(0.0, 1.0);
          }

          currentJob = currentJob.copyWith(
            status: DownloadStatus.downloading,
            progress: prog,
            downloadedBytes: downloaded,
            totalBytes: total,
            speedBytesPerSec: speed,
            etaSeconds: eta,
          );
          yield currentJob;
        }
      }
    }

    await stderrFuture.catchError((_) {});

    final exitCode = await process.exitCode;
    if (exitCode == 0) {
      yield currentJob.copyWith(
        status: DownloadStatus.completed,
        progress: 1.0,
      );
    } else {
      final ex = errorInterpreter.interpret(
        stderrBuffer.toString(),
        exitCode: exitCode,
      );
      yield currentJob.copyWith(
        status: DownloadStatus.failed,
        error: ex.userFriendlyMessage,
      );
    }
  }
}
