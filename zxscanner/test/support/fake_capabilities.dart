import 'package:zxscanner/platform/capabilities.dart';

/// [Capabilities] a test sets as it needs.
class FakeCapabilities implements Capabilities {
  FakeCapabilities({
    this.startsOnCamera = true,
    this.canScanScreenArea = false,
    this.canOpenCameraSettings = true,
    this.canVibrate = true,
    this.canPickPhotos = true,
    this.canShare = true,
    this.canDropFiles = false,
  });

  @override
  bool startsOnCamera;

  @override
  bool canScanScreenArea;

  @override
  bool canOpenCameraSettings;

  @override
  bool canVibrate;

  @override
  bool canPickPhotos;

  @override
  bool canShare;

  /// Off: dropping needs the native plugin.
  @override
  bool canDropFiles;

  /// How many times the camera settings were opened.
  int cameraSettingsOpened = 0;

  @override
  Future<void> openCameraSettings() async => cameraSettingsOpened++;
}
