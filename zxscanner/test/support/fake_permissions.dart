import 'package:zxscanner/platform/permissions.dart';

/// [Permissions] a test sets as it needs: allowed by default.
class FakePermissions implements Permissions {
  FakePermissions({
    this.cameraPermit = Permit.allowed,
    this.photosPermit = Permit.allowed,
    this.canOpenPhotoSettings = true,
  });

  /// The camera's permission; `null` where it cannot be told.
  Permit? cameraPermit;

  /// The photo library's permission; `null` where there is none.
  Permit? photosPermit;

  @override
  bool canOpenPhotoSettings;

  /// How many times the camera and the photo library were read.
  int reads = 0;

  /// How many times the photo settings were opened.
  int photoSettingsOpened = 0;

  @override
  Future<Permit?> camera() async {
    reads++;
    return cameraPermit;
  }

  @override
  Future<Permit?> photos() async => photosPermit;

  @override
  Future<void> openPhotoSettings() async => photoSettingsOpened++;
}
