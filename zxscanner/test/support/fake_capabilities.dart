import 'package:zxscanner/platform/capabilities.dart';

/// [Capabilities] a test sets as it needs.
class FakeCapabilities implements Capabilities {
  FakeCapabilities({
    this.startsOnCamera = true,
    this.canScanScreenArea = false,
    this.canOpenCameraSettings = true,
  });

  @override
  bool startsOnCamera;

  @override
  bool canScanScreenArea;

  @override
  bool canOpenCameraSettings;

  /// How many times the camera settings were opened.
  int cameraSettingsOpened = 0;

  @override
  Future<void> openCameraSettings() async => cameraSettingsOpened++;
}
