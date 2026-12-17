import 'package:flutter/foundation.dart';
import 'package:zx_camera/zx_camera.dart';

/// Opens where the user turns camera access back on, for the scanner's
/// "Open Settings" ([BarcodeScanner.onOpenSettings]): the app's page of the
/// system's settings on Android and iOS, the camera's privacy page on macOS
/// and Windows. `null` where there is no such place to open (the web,
/// Linux), and the scanner offers "Try again" instead.
VoidCallback? get openCameraSettings {
  if (kIsWeb) {
    return null;
  }
  return switch (defaultTargetPlatform) {
    TargetPlatform.android ||
    TargetPlatform.iOS ||
    TargetPlatform.macOS ||
    TargetPlatform.windows => () => ZxCamera.openSettings().ignore(),
    _ => null,
  };
}
