import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zxscanner/platform/capabilities.dart';

void main() {
  SystemCapabilities on(TargetPlatform platform, {bool web = false}) =>
      SystemCapabilities(platform: platform, isWeb: web);

  test('phones and tablets start on the camera', () {
    expect(on(TargetPlatform.iOS).startsOnCamera, isTrue);
    expect(on(TargetPlatform.android).startsOnCamera, isTrue);
    expect(on(TargetPlatform.macOS).startsOnCamera, isFalse);
    expect(on(TargetPlatform.android, web: true).startsOnCamera, isFalse);
  });

  test('only desktop systems read an area of the screen', () {
    for (final TargetPlatform desktop in <TargetPlatform>[
      TargetPlatform.macOS,
      TargetPlatform.windows,
      TargetPlatform.linux,
    ]) {
      expect(on(desktop).canScanScreenArea, isTrue, reason: '$desktop');
      expect(on(desktop, web: true).canScanScreenArea, isFalse);
    }
    expect(on(TargetPlatform.iOS).canScanScreenArea, isFalse);
  });
  test('the camera settings open where the system has a page for them', () {
    for (final TargetPlatform platform in <TargetPlatform>[
      TargetPlatform.iOS,
      TargetPlatform.android,
      TargetPlatform.macOS,
      TargetPlatform.windows,
    ]) {
      expect(on(platform).canOpenCameraSettings, isTrue, reason: '$platform');
      expect(on(platform, web: true).canOpenCameraSettings, isFalse);
    }
    expect(on(TargetPlatform.linux).canOpenCameraSettings, isFalse);
  });
}
