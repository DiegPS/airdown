import 'dart:io';

import 'download_job.dart';
import 'media_info.dart';

abstract class ExtractorProvider {
  Future<MediaInfo> fetchMediaInfo(String url);

  Future<void> cancelInspection() async {}

  Stream<DownloadJob> executeDownload(
    DownloadJob job, {
    String? ffmpegLocation,
    void Function(Process process)? onProcessStarted,
  });
}

class InspectionCancelledException implements Exception {
  const InspectionCancelledException();

  @override
  String toString() => 'Inspection cancelled';
}
