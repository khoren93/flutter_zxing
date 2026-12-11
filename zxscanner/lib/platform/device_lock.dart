import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'lock/device_lock.dart' as system;

/// How the system proves it is the device's owner: names the unlock button.
enum LockMethod {
  /// Face ID on an iPhone or an iPad.
  faceId,

  /// Touch ID on an iPhone, an iPad or a Mac.
  touchId,

  /// A fingerprint on Android.
  fingerprint,

  /// The face on Android.
  face,

  /// Biometrics on Android, where the phone has more than one kind.
  biometrics,

  /// Windows Hello: a face, a fingerprint or the PIN.
  windowsHello,

  /// The device's passcode, PIN, pattern or password alone.
  passcode,
}

/// How an unlock ended.
enum UnlockResult {
  /// The owner was recognised.
  unlocked,

  /// The face or the finger was not recognised.
  failed,

  /// The user, or the system, closed the prompt.
  cancelled,

  /// Too many tries: the system waits before it asks again.
  lockedOut,

  /// The device can no longer check its owner: no passcode is set.
  unavailable,
}

/// The texts of the system's prompt, in the app's language.
@immutable
class UnlockTexts {
  const UnlockTexts({required this.reason, required this.title});

  /// Why the app asks: under the title on Android, the only line on iOS,
  /// macOS and Windows.
  final String reason;

  /// The prompt's title on Android.
  final String title;
}

/// The device's own lock: Face ID, Touch ID, a fingerprint, Windows Hello
/// or the device's passcode. History is locked with it.
abstract interface class DeviceLock {
  /// Whether the system has a lock the app can ask: not Linux, nor the web.
  bool get supported;

  /// How this device checks its owner now, or `null` when it cannot: no
  /// passcode set, no such system (Linux, the web).
  Future<LockMethod?> method();

  /// Asks the system to check the owner.
  Future<UnlockResult> unlock(UnlockTexts texts);
}

/// [DeviceLock] of a system without one: Linux and the web.
class NoDeviceLock implements DeviceLock {
  const NoDeviceLock();

  @override
  bool get supported => false;

  @override
  Future<LockMethod?> method() async => null;

  @override
  Future<UnlockResult> unlock(UnlockTexts texts) async =>
      UnlockResult.unavailable;
}

/// The [DeviceLock] of [platform]: `local_auth` on Android, iOS, macOS and
/// Windows; none on Linux and the web.
DeviceLock deviceLockFor(TargetPlatform platform, {bool? isWeb}) =>
    !(isWeb ?? kIsWeb) && platform != TargetPlatform.linux
    ? system.systemDeviceLock(platform)
    : const NoDeviceLock();

/// The device's lock; tests override it with a fake.
final Provider<DeviceLock> deviceLockProvider = Provider<DeviceLock>(
  (Ref ref) => deviceLockFor(defaultTargetPlatform),
);
