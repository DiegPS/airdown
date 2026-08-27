import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../components/process_runner.dart';
import '../diagnostics/app_diagnostics.dart';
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
  Process? _inspectionProcess;
  bool _inspectionCancelled = false;

  YtDlpProvider({
    required this.ytDlpExecutablePath,
    this.processRunner = const SystemProcessRunner(),
    this.errorInterpreter = const ErrorInterpreter(),
    this.presetEngine = const PresetEngine(),
    this.denoLocation,
  });

  @override
  Future<MediaInfo> fetchMediaInfo(String url) async {
    await cancelInspection();
    _inspectionCancelled = false;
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

    final process = await processRunner.start(ytDlpExecutablePath, args);
    _inspectionProcess = process;
    final outputFuture = process.stdout.transform(utf8.decoder).join();
    final errorFuture = process.stderr.transform(utf8.decoder).join();
    final exitCode = await process.exitCode;
    final output = await outputFuture;
    final error = await errorFuture;
    if (identical(_inspectionProcess, process)) _inspectionProcess = null;

    if (_inspectionCancelled) {
      throw const InspectionCancelledException();
    }

    if (exitCode != 0) {
      throw errorInterpreter.interpret(error, exitCode: exitCode);
    }

    try {
      final data = jsonDecode(output.trim()) as Map<String, dynamic>;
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
  Future<void> cancelInspection() async {
    final process = _inspectionProcess;
    if (process == null) return;
    _inspectionCancelled = true;
    _inspectionProcess = null;
    try {
      process.kill(ProcessSignal.sigterm);
      await process.exitCode.timeout(const Duration(milliseconds: 700));
    } on TimeoutException {
      try {
        process.kill(ProcessSignal.sigkill);
      } catch (error, stackTrace) {
        AppDiagnostics.record(
          'extractor.inspection_force_kill_failed',
          error: error,
          stackTrace: stackTrace,
          data: {'pid': process.pid},
        );
      }
    } catch (error, stackTrace) {
      AppDiagnostics.record(
        'extractor.inspection_termination_failed',
        error: error,
        stackTrace: stackTrace,
        data: {'pid': process.pid},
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

    var skippedByArchive = false;
    String? resolvedMainOutputPath;
    final chapterOutputPaths = <String>[];
    await for (final line in stdoutLines) {
      final lowerLine = line.toLowerCase();
      const outputMarker = '__AIRDOWN_FILE__';
      if (line.startsWith(outputMarker)) {
        final reportedPath = line.substring(outputMarker.length).trim();
        if (reportedPath.isNotEmpty) resolvedMainOutputPath = reportedPath;
        continue;
      }
      if (line.contains('[SplitChapters]') && line.contains('Destination:')) {
        final reportedPath = line.split('Destination:').last.trim();
        if (reportedPath.isNotEmpty &&
            !chapterOutputPaths.contains(reportedPath)) {
          chapterOutputPaths.add(reportedPath);
        }
      }
      if (lowerLine.contains('already been recorded in the archive') ||
          lowerLine.contains('has already been downloaded')) {
        skippedByArchive = true;
      }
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

    await stderrFuture.catchError((Object error, StackTrace stackTrace) {
      AppDiagnostics.record(
        'extractor.stderr_read_failed',
        error: error,
        stackTrace: stackTrace,
      );
    });

    final exitCode = await process.exitCode;
    if (exitCode == 0) {
      final mainOutputPath = resolvedMainOutputPath ?? job.outputPath;
      yield currentJob.copyWith(
        status: skippedByArchive
            ? DownloadStatus.skipped
            : DownloadStatus.completed,
        progress: 1.0,
        outputPath: mainOutputPath,
        outputPaths: [mainOutputPath, ...chapterOutputPaths],
      );
    } else {
      final ex = errorInterpreter.interpret(
        stderrBuffer.toString(),
        exitCode: exitCode,
      );
      yield currentJob.copyWith(
        status: DownloadStatus.failed,
        error: ex.userFriendlyMessage,
        errorCode: ex.code,
      );
    }
  }
}
