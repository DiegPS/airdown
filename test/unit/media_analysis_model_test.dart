import 'package:airdown/core/tools/media_analysis_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('only recommends lossless MP4 remux for compatible streams', () {
    const compatible = MediaFileAnalysis(
      filePath: 'video.mkv',
      fileName: 'video.mkv',
      fileSizeBytes: 1,
      videoCodec: 'H264',
      audioCodec: 'AAC',
      subtitleTracks: ['mov_text (es)'],
    );
    const incompatible = MediaFileAnalysis(
      filePath: 'video.webm',
      fileName: 'video.webm',
      fileSizeBytes: 1,
      videoCodec: 'VP9',
      audioCodec: 'OPUS',
    );

    expect(compatible.canRemuxToUniversalMp4, isTrue);
    expect(
      compatible.recommendations.any((item) => item.actionType == 'remux_mp4'),
      isTrue,
    );
    expect(incompatible.canRemuxToUniversalMp4, isFalse);
    expect(
      incompatible.recommendations.any(
        (item) => item.actionType == 'remux_mp4',
      ),
      isFalse,
    );
  });
}
