import 'dart:async';
import 'dart:io';

import 'download_history_storage.dart';
import 'download_job.dart';
import 'extractor_provider.dart';
import 'ffprobe_verifier.dart';

typedef ProcessTerminator = Future<void> Function(Process process, bool force);

class DownloadQueueService {
  final ExtractorProvider extractorProvider;
  final FfprobeVerifier? ffprobeVerifier;
  final DownloadHistoryStorage? historyStorage;
  final ProcessTerminator _processTerminator;
  String? ffmpegLocation;
  int maxConcurrentDownloads;
  Future<void> Function()? onOutdatedExtractorDetected;

  final List<DownloadJob> _jobs = [];
  final Map<String, StreamSubscription<DownloadJob>> _subscriptions = {};
  final Map<String, Process> _processes = {};
  final StreamController<List<DownloadJob>> _jobsController =
      StreamController<List<DownloadJob>>.broadcast();
  Future<void>? _extractorRepairFuture;
  Object? lastHistoryPersistenceError;
  bool _isShuttingDown = false;
  bool _isDisposed = false;

  DownloadQueueService({
    required this.extractorProvider,
    this.ffprobeVerifier,
    this.historyStorage,
    this.ffmpegLocation,
    this.maxConcurrentDownloads = 3,
    this.onOutdatedExtractorDetected,
    ProcessTerminator? processTerminator,
  }) : _processTerminator = processTerminator ?? _terminateProcessTree;

  Stream<List<DownloadJob>> get jobsStream => _jobsController.stream;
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
        newIndex >= _jobs.length) {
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
    final startIdx = _jobs.indexWhere((j) => j.id == id);
    if (startIdx != -1) {
      _jobs[startIdx] = job.copyWith(status: DownloadStatus.downloading);
      _notify();
    }

    final stream = extractorProvider.executeDownload(
      job,
      ffmpegLocation: ffmpegLocation,
      onProcessStarted: (proc) {
        _processes[id] = proc;
      },
    );

    _subscriptions[id] = stream.listen(
      (updatedJob) async {
        final idx = _jobs.indexWhere((j) => j.id == id);
        if (idx == -1) return;

        if (updatedJob.status == DownloadStatus.completed) {
          // Perform FFprobe verification if available
          if (ffprobeVerifier != null &&
              File(updatedJob.outputPath).existsSync()) {
            _jobs[idx] = updatedJob.copyWith(status: DownloadStatus.verifying);
            _notify();

            final verifyRes = await ffprobeVerifier!.verifyFile(
              updatedJob.outputPath,
            );
            if (!verifyRes.isValid) {
              _jobs[idx] = updatedJob.copyWith(
                status: DownloadStatus.failed,
                error: 'Verificación fallida: ${verifyRes.error}',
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
            _cleanupJob(id);
            _jobs[idx] = updatedJob.copyWith(
              status: DownloadStatus.queued,
              error: 'Actualizando motor y reintentando automáticamente...',
              extractorRepairAttempts: updatedJob.extractorRepairAttempts + 1,
            );
            _notify();
            _saveHistory();

            try {
              await _repairExtractor();
            } catch (error) {
              final failedIdx = _jobs.indexWhere((job) => job.id == id);
              if (failedIdx != -1) {
                _jobs[failedIdx] = _jobs[failedIdx].copyWith(
                  status: DownloadStatus.failed,
                  error: 'No se pudo actualizar el motor de descargas: $error',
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
      },
      onError: (err) {
        final idx = _jobs.indexWhere((j) => j.id == id);
        if (idx != -1) {
          _jobs[idx] = _jobs[idx].copyWith(
            status: DownloadStatus.failed,
            error: err.toString(),
          );
        }
        _cleanupJob(id);
        _notify();
        _saveHistory();
        _processNext();
      },
      onDone: () {
        _cleanupJob(id);
        _processNext();
      },
    );
  }

  void _cleanupJob(String id) {
    _subscriptions[id]?.cancel();
    _subscriptions.remove(id);
    _processes.remove(id);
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
        } catch (_) {}
      }
    } catch (_) {
      if (!forceImmediately) {
        try {
          await _processTerminator(process, true);
        } catch (_) {}
      } else {
        try {
          process.kill(ProcessSignal.sigkill);
        } catch (_) {}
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
      } catch (_) {}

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

    for (var index = 0; index < _jobs.length; index++) {
      final job = _jobs[index];
      if (job.status.isActive || job.status == DownloadStatus.queued) {
        _jobs[index] = job.copyWith(
          status: DownloadStatus.paused,
          error: pauseJobs
              ? 'Pausado al cerrar AirDown. Puedes reanudar esta descarga.'
              : 'AirDown se cerró durante la descarga. Puedes reanudarla.',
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
      }
    }

    await Future.wait(
      _subscriptions.values.map((subscription) async {
        try {
          await subscription.cancel();
        } catch (_) {}
      }),
    );
    _subscriptions.clear();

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
    return error.contains('nsig') ||
        error.contains('desactualizado') ||
        error.contains('signature');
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
    for (final proc in _processes.values) {
      try {
        proc.kill();
      } catch (_) {}
    }
    _processes.clear();
    _disposeResources();
  }

  void _disposeResources() {
    if (_isDisposed) return;
    _isDisposed = true;
    _jobsController.close();
  }
}
