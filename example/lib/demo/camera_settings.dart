import 'package:app_settings/app_settings.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens where the user turns camera access back on, for the scanner's
/// "Open Settings" ([BarcodeScanner.onOpenSettings]); `null` where there is
/// no such place to open (the web, Linux), and the scanner offers "Try
/// again" instead.
VoidCallback? get openCameraSettings {
  if (kIsWeb) {
    return null;
  }
  return switch (defaultTargetPlatform) {
    TargetPlatform.windows => () => launchUrl(
      Uri.parse('ms-settings:privacy-webcam'),
    ),
    TargetPlatform.macOS => () => AppSettings.openAppSettings(
      type: AppSettingsType.camera,
    ),
    TargetPlatform.android ||
    TargetPlatform.iOS => () => AppSettings.openAppSettings(),
    _ => null,
  };
}
