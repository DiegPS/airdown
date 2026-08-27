import 'package:airdown/core/tools/media_input_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MediaInputValidator', () {
    test('accepts valid timestamps and rejects malformed clock values', () {
      expect(MediaInputValidator.parseTimestamp('01:02:03'), 3723);
      expect(MediaInputValidator.parseTimestamp('90:00'), 5400);
      expect(MediaInputValidator.parseTimestamp('01:75'), isNull);
      expect(MediaInputValidator.parseTimestamp('-1'), isNull);
      expect(MediaInputValidator.parseTimestamp('abc'), isNull);
    });

    test('requires the end of a range to follow its start', () {
      expect(MediaInputValidator.validateRange('00:10', '00:20'), isNull);
      expect(
        MediaInputValidator.validateRange('00:20', '00:10'),
        MediaInputValidationError.endNotAfterStart,
      );
      expect(
        MediaInputValidator.validateRange('bad', '00:10'),
        MediaInputValidationError.invalidTimestamp,
      );
    });

    test('validates positive durations and playlist ranges', () {
      expect(MediaInputValidator.validateDuration('5.5'), isNull);
      expect(
        MediaInputValidator.validateDuration('0'),
        MediaInputValidationError.invalidDuration,
      );
      expect(MediaInputValidator.validatePlaylistRange('1:20'), isNull);
      expect(
        MediaInputValidator.validatePlaylistRange('20:1'),
        MediaInputValidationError.invalidPlaylistRange,
      );
    });
  });
}
