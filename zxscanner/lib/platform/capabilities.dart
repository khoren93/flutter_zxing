import 'package:app_settings/app_settings.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// What this system can do. Where it cannot, the app says so in its UI
/// instead of failing quietly.
abstract interface class Capabilities {
  /// Phones and tablets open on the camera; desktops and the web open on
  /// drop, paste, files and the webcam.
  bool get startsOnCamera;

  /// Reading a code from an area of the screen: desktop systems only.
  bool get canScanScreenArea;

  /// Phones and tablets: the scanner's own haptic and click sound.
  bool get canVibrate;

  /// A photo library to pick from: phones and tablets. Elsewhere photos
  /// are files.
  bool get canPickPhotos;

  /// A system share sheet: not on Linux.
  bool get canShare;

  /// Files dropped on the app are read: from other apps or the desktop.
  /// Not on iOS and iPadOS yet: `desktop_drop` gains them in 0.9, which
  /// needs a `cross_file` that share_plus and file_picker do not take yet.
  bool get canDropFiles;

  /// Whether the system has a page where the user allows the camera for
  /// this app: not on Linux, nor on the web, where the browser asks.
  bool get canOpenCameraSettings;

  /// Opens that page: the app's settings on Android and iOS, the camera's
  /// privacy settings on macOS and Windows.
  Future<void> openCameraSettings();
}

/// The capabilities of the system the app runs on.
class SystemCapabilities implements Capabilities {
  const SystemCapabilities({required this.platform, required this.isWeb});

  /// The system the app runs on now.
  factory SystemCapabilities.current() =>
      SystemCapabilities(platform: defaultTargetPlatform, isWeb: kIsWeb);

  /// The operating system, also under a browser.
  final TargetPlatform platform;

  /// Whether the app runs in a browser.
  final bool isWeb;

  bool get _isMobile =>
      platform == TargetPlatform.android || platform == TargetPlatform.iOS;

  @override
  bool get startsOnCamera => !isWeb && _isMobile;

  @override
  bool get canVibrate => !isWeb && _isMobile;

  @override
  bool get canPickPhotos => !isWeb && _isMobile;

  @override
  bool get canShare => isWeb || platform != TargetPlatform.linux;

  @override
  bool get canDropFiles => isWeb || platform != TargetPlatform.iOS;

  @override
  bool get canScanScreenArea =>
      !isWeb &&
      (platform == TargetPlatform.macOS ||
          platform == TargetPlatform.windows ||
          platform == TargetPlatform.linux);

  @override
  bool get canOpenCameraSettings =>
      !isWeb &&
      (_isMobile ||
          platform == TargetPlatform.macOS ||
          platform == TargetPlatform.windows);

  @override
  Future<void> openCameraSettings() async {
    if (!canOpenCameraSettings) {
      return;
    }
    if (platform == TargetPlatform.windows) {
      await launchUrl(Uri.parse('ms-settings:privacy-webcam'));
    } else if (platform == TargetPlatform.macOS) {
      await AppSettings.openAppSettings(type: AppSettingsType.camera);
    } else {
      await AppSettings.openAppSettings();
    }
  }
}

/// The capabilities of this system; tests override it with a fake.
final Provider<Capabilities> capabilitiesProvider = Provider<Capabilities>(
  (Ref ref) => SystemCapabilities.current(),
);
