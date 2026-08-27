enum MediaInputValidationError {
  invalidTimestamp,
  endNotAfterStart,
  invalidDuration,
  invalidPlaylistRange,
}

class MediaInputValidator {
  const MediaInputValidator._();

  static double? parseTimestamp(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    final parts = trimmed.split(':');
    if (parts.isEmpty || parts.length > 3) return null;
    var multiplier = 1.0;
    var total = 0.0;
    final reversed = parts.reversed.toList(growable: false);
    for (var index = 0; index < reversed.length; index++) {
      final part = reversed[index];
      final number = double.tryParse(part);
      if (number == null || number < 0 || !number.isFinite) return null;
      if (index < reversed.length - 1 && number >= 60) return null;
      total += number * multiplier;
      multiplier *= 60;
    }
    return total;
  }

  static MediaInputValidationError? validateRange(String start, String end) {
    final from = parseTimestamp(start);
    final to = parseTimestamp(end);
    if (from == null || to == null) {
      return MediaInputValidationError.invalidTimestamp;
    }
    if (to <= from) return MediaInputValidationError.endNotAfterStart;
    return null;
  }

  static MediaInputValidationError? validateDuration(String value) {
    final duration = double.tryParse(value.trim());
    if (duration == null || !duration.isFinite || duration <= 0) {
      return MediaInputValidationError.invalidDuration;
    }
    return null;
  }

  static MediaInputValidationError? validatePlaylistRange(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    final match = RegExp(r'^(\d+)(?::(\d+))?$').firstMatch(trimmed);
    if (match == null) return MediaInputValidationError.invalidPlaylistRange;
    final start = int.tryParse(match.group(1)!);
    final end = match.group(2) == null ? null : int.tryParse(match.group(2)!);
    if (start == null || start < 1 || (end != null && end < start)) {
      return MediaInputValidationError.invalidPlaylistRange;
    }
    return null;
  }
}
