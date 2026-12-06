import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What this system can do. Where it cannot, the app says so in its UI
/// instead of failing quietly.
abstract interface class Capabilities {
  /// Phones and tablets open on the camera; desktops and the web open on
  /// drop, paste, files and the webcam.
  bool get startsOnCamera;

  /// Reading a code from an area of the screen: desktop systems only.
  bool get canScanScreenArea;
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
  bool get canScanScreenArea =>
      !isWeb &&
      (platform == TargetPlatform.macOS ||
          platform == TargetPlatform.windows ||
          platform == TargetPlatform.linux);
}

/// The capabilities of this system; tests override it with a fake.
final Provider<Capabilities> capabilitiesProvider = Provider<Capabilities>(
  (Ref ref) => SystemCapabilities.current(),
);
