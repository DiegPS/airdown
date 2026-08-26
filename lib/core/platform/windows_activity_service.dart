import 'dart:io';

import 'package:flutter/services.dart';

/// Keeps Windows awake during long jobs and mirrors aggregate progress on the
/// taskbar button. Calls are best-effort so other desktop platforms and tests
/// remain unaffected.
class WindowsActivityService {
  static const _channel = MethodChannel('airdown/windows_activity');

  const WindowsActivityService();

  Future<void> sync({required bool active, double? progress}) async {
    if (!Platform.isWindows ||
        Platform.environment.containsKey('FLUTTER_TEST')) {
      return;
    }
    try {
      await _channel.invokeMethod<void>('setActivity', {
        'active': active,
        'progress': progress?.clamp(0.0, 1.0),
      });
    } on PlatformException {
      // The native integration is optional in non-Windows development builds.
    } on MissingPluginException {
      // Expected when running against a runner without the native channel.
    }
  }
}
