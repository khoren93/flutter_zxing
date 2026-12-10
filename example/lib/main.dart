// The flutter_zxing demo: scan with the scanner templates, create styled
// codes and export them, read every code in a photo, and keep a history.
// Runs on Android, iOS, macOS, Windows, Linux and the web.
//
// Other entry points: lib/showcase.dart (the templates and test codes),
// lib/diagnostics.dart (engine settings and numbers), lib/legacy_3x.dart (the
// 3.x API).
// material.dart is deprecated since Flutter 3.47 in favour of package:material_ui,
// which needs Flutter 3.47; the example still supports Flutter 3.41.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
// The camera plugin switch is outside the public API.
// ignore: implementation_imports
import 'package:flutter_zxing/src/scanning/scanner_controller.dart'
    show ScannerCameraPlugin, ScannerControllerDebug;

import 'demo/app.dart';

void main() {
  // `--dart-define=CAMERA=camera` scans with the camera plugin instead of
  // zx_camera, to compare the two.
  if (const String.fromEnvironment('CAMERA') == 'camera') {
    ScannerControllerDebug.cameraPlugin = ScannerCameraPlugin.camera;
  }
  runApp(const DemoApp());
}
