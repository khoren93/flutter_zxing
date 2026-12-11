import 'package:app_settings/app_settings.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zx_camera/zx_camera.dart';

import 'system_channel.dart';

/// How far the system lets the app use something, as Settings › Privacy
/// and lock shows it.
enum Permit {
  /// The app may use it.
  allowed,

  /// The system has not asked the user yet: it asks when the app first
  /// needs it.
  notAsked,

  /// The user or the system has refused it: only the system's settings
  /// allow it again.
  notAllowed,

  /// Turned off for the whole device, such as location services.
  serviceOff,

  /// The app needs no permission for it: the system's picker gives it only
  /// what the user picks.
  notNeeded,
}

/// The permissions of the app that Settings shows besides the location
/// (`Location.access`). Read without asking: opening Settings never shows
/// the system's question.
///
/// This one tells nothing; [SystemPermissions] is the real one, and tests
/// put a fake in its place.
class Permissions {
  const Permissions();

  /// The camera; `null` where it cannot be told.
  Future<Permit?> camera() async => null;

  /// The photo library; `null` where the app has none (photos are files
  /// there).
  Future<Permit?> photos() async => null;

  /// Whether [openPhotoSettings] can show the system's settings.
  bool get canOpenPhotoSettings => false;

  /// The system's settings where the photo library is allowed.
  Future<void> openPhotoSettings() async {}
}

/// The system's permissions: the camera through zx_camera (the same check
/// the scanner makes, without its question), and on iOS the photo library
/// through the app's own code in the runner.
class SystemPermissions extends Permissions {
  const SystemPermissions({
    required this.platform,
    required this.isWeb,
    this.channel = systemChannel,
    this.checkCamera = ZxCamera.checkPermission,
  });

  /// The system for the current device.
  factory SystemPermissions.current() =>
      SystemPermissions(platform: defaultTargetPlatform, isWeb: kIsWeb);

  final TargetPlatform platform;
  final bool isWeb;
  final MethodChannel channel;

  /// Reads the camera's permission without asking; tests replace it.
  final Future<ZxCameraPermission> Function() checkCamera;

  bool get _ios => !isWeb && platform == TargetPlatform.iOS;

  bool get _android => !isWeb && platform == TargetPlatform.android;

  @override
  Future<Permit?> camera() async {
    final ZxCameraPermission permission;
    try {
      permission = await checkCamera();
    } on Object {
      return null;
    }
    return switch (permission) {
      ZxCameraPermission.granted => Permit.allowed,
      ZxCameraPermission.blocked => Permit.notAllowed,
      // Android tells a refusal only when it asks again; the scanner asked
      // at the first scan, so not allowed is the likely truth, and its
      // settings are the way to allow it.
      ZxCameraPermission.denied when _android => Permit.notAllowed,
      ZxCameraPermission.denied => Permit.notAsked,
    };
  }

  @override
  Future<Permit?> photos() async {
    // The system's photo picker gives the app only the photos picked, and
    // codes are saved to Pictures without a permission.
    if (_android) {
      return Permit.notNeeded;
    }
    if (!_ios) {
      return null;
    }
    // Picking needs no permission either; saving a code to Photos asks once
    // to add only.
    try {
      return switch (await channel.invokeMethod<String>('photosAccess')) {
        'allowed' => Permit.allowed,
        'notAsked' => Permit.notAsked,
        'notAllowed' => Permit.notAllowed,
        _ => null,
      };
    } on Object {
      return null;
    }
  }

  @override
  bool get canOpenPhotoSettings => _ios;

  @override
  Future<void> openPhotoSettings() async {
    if (!canOpenPhotoSettings) {
      return;
    }
    try {
      await AppSettings.openAppSettings();
    } on Object {
      // No settings to show.
    }
  }
}

/// The app's [Permissions]; tests override it.
final Provider<Permissions> permissionsProvider = Provider<Permissions>(
  (Ref ref) => SystemPermissions.current(),
);
