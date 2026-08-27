import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../components/process_runner.dart';
import '../diagnostics/app_diagnostics.dart';
import 'download_history_storage.dart';
import 'download_job.dart';
import 'extractor_provider.dart';
import 'ffprobe_verifier.dart';
import 'preset_engine.dart';

typedef ProcessTerminator = Future<void> Function(Process process, bool force);
typedef OutputFileExists = bool Function(String path);

class DownloadQueueService {
  final ExtractorProvider extractorProvider;
  final FfprobeVerifier? ffprobeVerifier;
  final DownloadHistoryStorage? historyStorage;
  final ProcessTerminator _processTerminator;
  final ProcessRunner processRunner;
  final OutputFileExists outputFileExists;
  String? ffmpegLocation;
  int maxConcurrentDownloads;
  Future<void> Function()? onOutdatedExtractorDetected;

  final List<DownloadJob> _jobs = [];
  final Map<String, StreamSubscription<DownloadJob>> _subscriptions = {};
  final Map<String, Process> _processes = {};
  final Map<String, int> _runTokens = {};
  final StreamController<List<DownloadJob>> _jobsController =
      StreamController<List<DownloadJob>>.broadcast();
  final StreamController<Object> _persistenceErrorsController =
      StreamController<Object>.broadcast();
  Future<void>? _extractorRepairFuture;
  Object? lastHistoryPersistenceError;
  bool _isShuttingDown = false;
  bool _isDisposed = false;
  int _nextRunToken = 0;

  DownloadQueueService({
    required this.extractorProvider,
    this.ffprobeVerifier,
    this.historyStorage,
    this.ffmpegLocation,
    this.maxConcurrentDownloads = 3,
    this.onOutdatedExtractorDetected,
    this.processRunner = const SystemProcessRunner(),
    this.outputFileExists = _systemOutputFileExists,
    ProcessTerminator? processTerminator,
  }) : _processTerminator = processTerminator ?? _terminateProcessTree;

  Stream<List<DownloadJob>> get jobsStream => _jobsController.stream;
  Stream<Object> get persistenceErrors => _persistenceErrorsController.stream;
  List<DownloadJob> get jobs => List.unmodifiable(_jobs);

  int get activeJobsCount => _jobs.where((j) => j.status.isActive).length;
  bool get hasActiveJobs => activeJobsCount > 0;

  void setMaxConcurrentDownloads(int value) {
    maxConcurrentDownloads = value.clamp(1, 6);
    _processNext();
  }

  Future<void> initialize() async {
    if (historyStorage != null) {
      final loadedJobs = await historyStorage!.loadHistory();
      if (loadedJobs.isNotEmpty) {
        _jobs.clear();
        _jobs.addAll(loadedJobs);
        _notify();
      }
    }
  }

  DownloadJob? getJob(String id) {
    try {
      return _jobs.firstWhere((j) => j.id == id);
    } catch (_) {
      return null;
    }
  }

  void addJob(DownloadJob job) {
    _jobs.add(job);
    _notify();
    _saveHistory();
    _processNext();
  }

  void addPlaylistJobs(List<DownloadJob> jobs) {
    _jobs.addAll(jobs);
    _notify();
    _saveHistory();
    _processNext();
  }

  Future<void> pauseJob(String id) async {
    final index = _jobs.indexWhere((j) => j.id == id);
    if (index == -1) return;

    final job = _jobs[index];
    if (job.status == DownloadStatus.queued) {
      _jobs[index] = job.copyWith(status: DownloadStatus.paused);
      _notify();
      _saveHistory();
      return;
    }

    if (job.status.isActive) {
      _invalidateRun(id);
      await _subscriptions[id]?.cancel();
      _subscriptions.remove(id);
      await _stopProcessGracefully(id);

      _jobs[index] = job.copyWith(status: DownloadStatus.paused);
      _notify();
      _saveHistory();
      _processNext();
    }
  }

  void resumeJob(String id) {
    final index = _jobs.indexWhere((j) => j.id == id);
    if (index == -1) return;

    final job = _jobs[index];
    if (job.status == DownloadStatus.paused) {
      _jobs[index] = job.copyWith(status: DownloadStatus.queued);
      _notify();
      _saveHistory();
      _processNext();
    }
  }

  Future<void> cancelJob(String id) async {
    final index = _jobs.indexWhere((j) => j.id == id);
    if (index == -1) return;

    _invalidateRun(id);
    await _subscriptions[id]?.cancel();
    _subscriptions.remove(id);
    await _stopProcessGracefully(id);

    _jobs[index] = _jobs[index].copyWith(status: DownloadStatus.canceled);
    _notify();
    _saveHistory();
    _processNext();
  }

  void retryJob(String id) {
    final index = _jobs.indexWhere((j) => j.id == id);
    if (index == -1) return;

    _jobs[index] = _jobs[index].copyWith(
      status: DownloadStatus.queued,
      progress: 0.0,
      clearError: true,
      downloadedBytes: 0,
      extractorRepairAttempts: 0,
    );
    _notify();
    _saveHistory();
    _processNext();
  }

  Future<void> removeJob(String id) async {
    await cancelJob(id);
    _jobs.removeWhere((j) => j.id == id);
    _notify();
    _saveHistory();
    _processNext();
  }

  void reorderJobs(int oldIndex, int newIndex) {
    if (oldIndex < 0 ||
        oldIndex >= _jobs.length ||
        newIndex < 0 ||
        newIndex > _jobs.length) {
      return;
    }
    final item = _jobs.removeAt(oldIndex);
    _jobs.insert(newIndex, item);
    _notify();
    _saveHistory();
  }

  void clearCompleted() {
    _jobs.removeWhere(
      (j) =>
          j.status == DownloadStatus.completed ||
          j.status == DownloadStatus.skipped ||
          j.status == DownloadStatus.canceled,
    );
    _notify();
    _saveHistory();
  }

  void _notify() {
    _jobsController.add(List.unmodifiable(_jobs));
  }

  void _saveHistory() {
    historyStorage
        ?.saveHistory(_jobs)
        .then((_) {
          lastHistoryPersistenceError = null;
        })
        .catchError((Object error) {
          lastHistoryPersistenceError = error;
          if (!_persistenceErrorsController.isClosed) {
            _persistenceErrorsController.add(error);
          }
        });
  }

  void _processNext() {
    if (_isShuttingDown || _isDisposed || _extractorRepairFuture != null) {
      return;
    }
    while (activeJobsCount < maxConcurrentDownloads) {
      final nextQueuedIndex = _jobs.indexWhere(
        (j) => j.status == DownloadStatus.queued,
      );
      if (nextQueuedIndex == -1) return;
      _startJob(_jobs[nextQueuedIndex]);
    }
  }

  void _startJob(DownloadJob job) {
    final id = job.id;
    final runToken = ++_nextRunToken;
    _runTokens[id] = runToken;
    final startIdx = _jobs.indexWhere((j) => j.id == id);
    if (startIdx != -1) {
      _jobs[startIdx] = job.copyWith(status: DownloadStatus.downloading);
      _notify();
    }

    final stream = extractorProvider.executeDownload(
      job,
      ffmpegLocation: ffmpegLocation,
      onProcessStarted: (proc) {
        if (_isCurrentRun(id, runToken)) {
          _processes[id] = proc;
        } else {
          unawaited(_processTerminator(proc, true));
        }
      },
    );

    _subscriptions[id] = stream.listen(
      (updatedJob) async {
        final subscription = _subscriptions[id];
        subscription?.pause();
        try {
          if (!_isCurrentRun(id, runToken)) return;
          final idx = _jobs.indexWhere((j) => j.id == id);
          if (idx == -1) return;

          if (updatedJob.status == DownloadStatus.skipped) {
            _jobs[idx] = updatedJob;
            _cleanupJob(id);
            _notify();
            _saveHistory();
            _processNext();
          } else if (updatedJob.status == DownloadStatus.completed) {
            updatedJob = await _registerProducedFiles(updatedJob);
            if (!outputFileExists(updatedJob.outputPath)) {
              _jobs[idx] = updatedJob.copyWith(
                status: DownloadStatus.failed,
                error: 'El motor terminó sin producir el archivo esperado. Puede haber sido omitido por el historial de duplicados.',
                errorCode: 'outputMissing',
              );
              _cleanupJob(id);
              _notify();
              _saveHistory();
              _processNext();
              return;
            }

            if (updatedJob.burnSubtitles) {
              _jobs[idx] = updatedJob.copyWith(
                status: DownloadStatus.processing,
                progress: 0,
              );
              _notify();
              try {
                await _burnDownloadedSubtitles(
                  updatedJob,
                  onProgress: (progress) {
                    if (!_isCurrentRun(id, runToken)) return;
                    final progressIndex = _jobs.indexWhere(
                      (job) => job.id == id,
                    );
                    if (progressIndex == -1) return;
                    _jobs[progressIndex] = _jobs[progressIndex].copyWith(
                      status: DownloadStatus.processing,
                      progress: progress,
                    );
                    _notify();
                  },
                );
                if (!_isCurrentRun(id, runToken)) return;
              } catch (error) {
                if (!_isCurrentRun(id, runToken)) return;
                _jobs[idx] = updatedJob.copyWith(
                  status: DownloadStatus.failed,
                  error: 'No se pudieron quemar los subtítulos: $error',
                  errorCode: 'subtitleBurnFailed',
                );
                _cleanupJob(id);
                _notify();
                _saveHistory();
                _processNext();
                return;
              }
            }

            // Perform FFprobe verification if available
            if (ffprobeVerifier != null) {
              _jobs[idx] = updatedJob.copyWith(
                status: DownloadStatus.verifying,
              );
              _notify();

              final verifyRes = await ffprobeVerifier!.verifyFile(
                updatedJob.outputPath,
              );
              if (!_isCurrentRun(id, runToken)) return;
              if (!verifyRes.isValid) {
                _jobs[idx] = updatedJob.copyWith(
                  status: DownloadStatus.failed,
                  error: 'Verificación fallida: ${verifyRes.error}',
                  errorCode: 'verificationFailed',
                );
                _cleanupJob(id);
                _notify();
                _saveHistory();
                _processNext();
                return;
              }
            }

            _jobs[idx] = updatedJob;
            _cleanupJob(id);
            _notify();
            _saveHistory();
            _processNext();
          } else if (updatedJob.status == DownloadStatus.failed) {
            // Check for outdated extractor self-healing
            final err = (updatedJob.error ?? '').toLowerCase();
            if (_isOutdatedExtractorError(err) &&
                onOutdatedExtractorDetected != null &&
                updatedJob.extractorRepairAttempts < 1) {
              _cleanupJob(id, runToken: runToken, invalidateRun: false);
              _jobs[idx] = updatedJob.copyWith(
                status: DownloadStatus.queued,
                error: 'Actualizando motor y reintentando automáticamente...',
                errorCode: 'repairingExtractor',
                extractorRepairAttempts: updatedJob.extractorRepairAttempts + 1,
              );
              _notify();
              _saveHistory();

              try {
                await _repairExtractor();
                if (!_isCurrentRun(id, runToken)) return;
              } catch (error) {
                if (!_isCurrentRun(id, runToken)) return;
                final failedIdx = _jobs.indexWhere((job) => job.id == id);
                if (failedIdx != -1) {
                  _jobs[failedIdx] = _jobs[failedIdx].copyWith(
                    status: DownloadStatus.failed,
                    error:
                        'No se pudo actualizar el motor de descargas: $error',
                    errorCode: 'extractorRepairFailed',
                  );
                  _notify();
                  _saveHistory();
                }
                _processNext();
                return;
              }

              _processNext();
              return;
            }

            _jobs[idx] = updatedJob;
            _cleanupJob(id);
            _notify();
            _saveHistory();
            _processNext();
          } else {
            _jobs[idx] = updatedJob;
            _notify();
          }
        } finally {
          if (_isCurrentRun(id, runToken) &&
              identical(_subscriptions[id], subscription)) {
            subscription?.resume();
          }
        }
      },
      onError: (err) {
        if (!_isCurrentRun(id, runToken)) return;
        AppDiagnostics.record(
          'downloads.provider_stream_failed',
          level: AppDiagnosticLevel.error,
          error: err,
          data: {'jobId': id},
        );
        final idx = _jobs.indexWhere((j) => j.id == id);
        if (idx != -1) {
          _jobs[idx] = _jobs[idx].copyWith(
            status: DownloadStatus.failed,
            error: 'La comunicación con el motor de descargas se interrumpió.',
            errorCode: 'downloadInterrupted',
          );
        }
        _cleanupJob(id);
        _notify();
        _saveHistory();
        _processNext();
      },
      onDone: () {
        if (!_isCurrentRun(id, runToken)) return;
        final idx = _jobs.indexWhere((job) => job.id == id);
        if (idx != -1 && _jobs[idx].status.isActive) {
          _jobs[idx] = _jobs[idx].copyWith(
            status: DownloadStatus.failed,
            error: 'El motor terminó antes de informar un resultado final.',
            errorCode: 'downloadInterrupted',
          );
          _notify();
          _saveHistory();
        }
        _cleanupJob(id, runToken: runToken);
        _processNext();
      },
    );
  }

  static bool _systemOutputFileExists(String path) => File(path).existsSync();

  Future<DownloadJob> _registerProducedFiles(DownloadJob job) async {
    final paths = <String>{
      job.outputPath,
      ...job.outputPaths.where((path) => path.isNotEmpty),
    };
    if (job.splitChapters) {
      final chapterDirectory = Directory(
        const PresetEngine().buildChapterOutputDirectory(job.outputPath),
      );
      try {
        if (await chapterDirectory.exists()) {
          final chapterFiles = await chapterDirectory
              .list()
              .where((entry) => entry is File)
              .cast<File>()
              .map((file) => file.path)
              .toList();
          chapterFiles.sort();
          paths.addAll(chapterFiles);
        }
      } catch (error, stackTrace) {
        AppDiagnostics.record(
          'downloads.chapter_outputs_scan_failed',
          error: error,
          stackTrace: stackTrace,
          data: {'jobId': job.id},
        );
        // The main file remains usable even if the chapter folder cannot be read.
      }
    }
    return job.copyWith(outputPaths: paths.toList(growable: false));
  }

  bool _isCurrentRun(String id, int runToken) =>
      _runTokens[id] == runToken && !_isShuttingDown && !_isDisposed;

  void _invalidateRun(String id) {
    _runTokens.remove(id);
  }

  void _cleanupJob(String id, {int? runToken, bool invalidateRun = true}) {
    if (runToken != null && _runTokens[id] != runToken) return;
    if (invalidateRun) _runTokens.remove(id);
    _subscriptions[id]?.cancel();
    _subscriptions.remove(id);
    _processes.remove(id);
  }

  Future<void> _burnDownloadedSubtitles(
    DownloadJob job, {
    void Function(double progress)? onProgress,
  }) async {
    final output = File(job.outputPath);
    final directory = output.parent;
    final baseName = p.basenameWithoutExtension(output.path).toLowerCase();
    final subtitleFiles = await directory
        .list()
        .where((entity) => entity is File)
        .cast<File>()
        .where((file) {
          final name = p.basename(file.path).toLowerCase();
          final extension = p.extension(name);
          return name.startsWith('$baseName.') &&
              const {'.srt', '.ass', '.ssa', '.vtt'}.contains(extension);
        })
        .toList();
    if (subtitleFiles.isEmpty) {
      throw StateError('No se encontró una pista de subtítulos descargada.');
    }

    final preferredLanguages = (job.subtitleLanguages ?? '')
        .split(',')
        .map((value) => value.replaceAll('.*', '').trim().toLowerCase())
        .where((value) => value.isNotEmpty)
        .toList();
    subtitleFiles.sort((left, right) {
      int priority(File file) {
        final name = p.basename(file.path).toLowerCase();
        final index = preferredLanguages.indexWhere(
          (language) => name.contains('.$language.'),
        );
        return index < 0 ? preferredLanguages.length : index;
      }

      return priority(left).compareTo(priority(right));
    });

    final subtitle = subtitleFiles.first;
    final extension = p.extension(output.path);
    final temporary = File(
      p.join(
        directory.path,
        '${p.basenameWithoutExtension(output.path)}.airdown_burn$extension',
      ),
    );
    final backup = File('${output.path}.airdown_original');
    if (await temporary.exists()) await temporary.delete();
    if (await backup.exists()) await backup.delete();

    final escapedSubtitle = subtitle.path
        .replaceAll('\\', '/')
        .replaceAll(':', r'\:')
        .replaceAll("'", r"\'");
    final ffmpegPath = p.join(ffmpegLocation!, 'ffmpeg.exe');
    final process = await processRunner.start(ffmpegPath, [
      '-y',
      '-hide_banner',
      '-progress',
      'pipe:1',
      '-stats_period',
      '0.25',
      '-nostats',
      '-nostdin',
      '-i',
      output.path,
      '-vf',
      "subtitles=filename='$escapedSubtitle'",
      '-c:v',
      'libx264',
      '-preset',
      'fast',
      '-crf',
      '18',
      '-c:a',
      'copy',
      temporary.path,
    ]);
    _processes[job.id] = process;
    final duration = job.durationSeconds;
    final stdoutFuture = process.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .forEach((line) {
          if (duration == null || duration <= 0 || onProgress == null) return;
          final separator = line.indexOf('=');
          if (separator < 0) return;
          final key = line.substring(0, separator);
          final value = line.substring(separator + 1);
          double? seconds;
          if (key == 'out_time_us' || key == 'out_time_ms') {
            seconds = (double.tryParse(value) ?? 0) / 1000000;
          } else if (key == 'out_time') {
            final parts = value.split(':');
            if (parts.length == 3) {
              seconds =
                  (double.tryParse(parts[0]) ?? 0) * 3600 +
                  (double.tryParse(parts[1]) ?? 0) * 60 +
                  (double.tryParse(parts[2]) ?? 0);
            }
          }
          if (seconds != null) {
            onProgress((seconds / duration).clamp(0.0, 0.99));
          }
        });
    final stderrFuture = process.stderr
        .transform(systemEncoding.decoder)
        .join();
    final exitCode = await process.exitCode;
    await stdoutFuture;
    final stderr = await stderrFuture;
    _processes.remove(job.id);
    if (exitCode != 0 || !await temporary.exists()) {
      if (await temporary.exists()) await temporary.delete();
      throw StateError(
        stderr.trim().isEmpty
            ? 'FFmpeg no generó el archivo final.'
            : stderr.trim(),
      );
    }

    await output.rename(backup.path);
    try {
      await temporary.rename(output.path);
      await backup.delete();
      for (final file in subtitleFiles) {
        if (await file.exists()) await file.delete();
      }
    } catch (_) {
      if (!await output.exists() && await backup.exists()) {
        await backup.rename(output.path);
      }
      rethrow;
    }
  }

  Future<void> _stopProcessGracefully(
    String id, {
    Duration timeout = const Duration(seconds: 2),
    bool forceImmediately = false,
  }) async {
    final process = _processes.remove(id);
    if (process == null) return;
    try {
      await _processTerminator(process, forceImmediately);
      await process.exitCode.timeout(timeout);
      return;
    } on TimeoutException {
      if (!forceImmediately) {
        try {
          await _processTerminator(process, true);
          await process.exitCode.timeout(const Duration(seconds: 1));
        } catch (error, stackTrace) {
          AppDiagnostics.record(
            'process.force_termination_failed',
            error: error,
            stackTrace: stackTrace,
            data: {'jobId': id},
          );
        }
      }
    } catch (error, stackTrace) {
      AppDiagnostics.record(
        'process.graceful_termination_failed',
        error: error,
        stackTrace: stackTrace,
        data: {'jobId': id},
      );
      if (!forceImmediately) {
        try {
          await _processTerminator(process, true);
        } catch (forceError, forceStackTrace) {
          AppDiagnostics.record(
            'process.force_termination_failed',
            error: forceError,
            stackTrace: forceStackTrace,
            data: {'jobId': id},
          );
        }
      } else {
        try {
          process.kill(ProcessSignal.sigkill);
        } catch (killError, killStackTrace) {
          AppDiagnostics.record(
            'process.direct_kill_failed',
            error: killError,
            stackTrace: killStackTrace,
            data: {'jobId': id},
          );
        }
      }
    }
  }

  static Future<void> _terminateProcessTree(Process process, bool force) async {
    if (Platform.isWindows) {
      try {
        final arguments = <String>[
          '/PID',
          '${process.pid}',
          '/T',
          if (force) '/F',
        ];
        final result = await Process.run(
          'taskkill',
          arguments,
          runInShell: false,
        ).timeout(const Duration(seconds: 1));
        if (result.exitCode == 0) return;
      } catch (error, stackTrace) {
        AppDiagnostics.record(
          'process.taskkill_failed',
          error: error,
          stackTrace: stackTrace,
          data: {'pid': process.pid, 'force': force},
        );
      }

      // A forced direct kill is the final fallback if taskkill is unavailable.
      if (force) {
        process.kill(ProcessSignal.sigkill);
      }
      return;
    }

    process.kill(force ? ProcessSignal.sigkill : ProcessSignal.sigterm);
  }

  Future<void> shutdown({
    required bool pauseJobs,
    Duration gracefulTimeout = const Duration(seconds: 2),
  }) async {
    if (_isDisposed) return;
    _isShuttingDown = true;
    _runTokens.clear();

    for (var index = 0; index < _jobs.length; index++) {
      final job = _jobs[index];
      if (job.status.isActive || job.status == DownloadStatus.queued) {
        _jobs[index] = job.copyWith(
          status: DownloadStatus.paused,
          clearError: true,
        );
      }
    }
    _notify();

    if (historyStorage != null) {
      try {
        await historyStorage!.saveHistory(_jobs);
        await historyStorage!.flush();
        lastHistoryPersistenceError = null;
      } catch (error) {
        // A storage failure must never leave yt-dlp/FFmpeg running.
        lastHistoryPersistenceError = error;
        AppDiagnostics.record(
          'history.shutdown_flush_failed',
          level: AppDiagnosticLevel.error,
          error: error,
        );
      }
    }

    await Future.wait(
      _subscriptions.values.map((subscription) async {
        try {
          await subscription.cancel();
        } catch (error, stackTrace) {
          AppDiagnostics.record(
            'downloads.subscription_cancel_failed',
            error: error,
            stackTrace: stackTrace,
          );
        }
      }),
    );
    _subscriptions.clear();
    _runTokens.clear();

    final processIds = _processes.keys.toList(growable: false);
    await Future.wait(
      processIds.map(
        (id) => _stopProcessGracefully(
          id,
          timeout: gracefulTimeout,
          forceImmediately: !pauseJobs,
        ),
      ),
    );

    _disposeResources();
  }

  bool _isOutdatedExtractorError(String error) {
    return error.contains(
          'motor de compatibilidad parece estar desactualizado',
        ) ||
        error.contains('nsig extraction failed') ||
        error.contains('signature extraction failed') ||
        error.contains('signature solving failed') ||
        error.contains('failed to decrypt signature') ||
        error.contains('javascript challenge failed') ||
        error.contains('js challenge failed');
  }

  Future<void> _repairExtractor() {
    final existing = _extractorRepairFuture;
    if (existing != null) return existing;

    late final Future<void> operation;
    operation = Future<void>.sync(() => onOutdatedExtractorDetected!())
        .whenComplete(() {
          if (identical(_extractorRepairFuture, operation)) {
            _extractorRepairFuture = null;
          }
        });
    _extractorRepairFuture = operation;
    return operation;
  }

  void dispose() {
    if (_isDisposed) return;
    _isShuttingDown = true;
    for (final sub in _subscriptions.values) {
      sub.cancel();
    }
    _subscriptions.clear();
    _runTokens.clear();
    for (final proc in _processes.values) {
      try {
        proc.kill();
      } catch (error, stackTrace) {
        AppDiagnostics.record(
          'downloads.dispose_kill_failed',
          error: error,
          stackTrace: stackTrace,
          data: {'pid': proc.pid},
        );
      }
    }
    _processes.clear();
    _disposeResources();
  }

  void _disposeResources() {
    if (_isDisposed) return;
    _isDisposed = true;
    _jobsController.close();
    _persistenceErrorsController.close();
  }
}
