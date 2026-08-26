import 'dart:io';

import 'download_job.dart';
import 'media_info.dart';

abstract class ExtractorProvider {
  Future<MediaInfo> fetchMediaInfo(String url);

  Stream<DownloadJob> executeDownload(
    DownloadJob job, {
    String? ffmpegLocation,
    void Function(Process process)? onProcessStarted,
  });
}
