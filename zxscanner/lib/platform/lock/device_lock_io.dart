import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';

import '../device_lock.dart';
import '../system_channel.dart';

/// The lock of Android, iOS, macOS and Windows, through `local_auth`.
DeviceLock systemDeviceLock(TargetPlatform platform) =>
    LocalDeviceLock(platform);

/// [DeviceLock] through `local_auth`: biometrics with the device's passcode
/// to fall back on.
class LocalDeviceLock implements DeviceLock {
  LocalDeviceLock(this.platform, {this._channel = systemChannel});

  final TargetPlatform platform;
  final MethodChannel _channel;
  final LocalAuthentication _auth = LocalAuthentication();

  @override
  bool get supported => true;

  @override
  Future<LockMethod?> method() async {
    try {
      if (!await _auth.isDeviceSupported()) {
        return null;
      }
      if (platform == TargetPlatform.windows) {
        return LockMethod.windowsHello;
      }
      final List<BiometricType> enrolled = await _auth.getAvailableBiometrics();
      if (enrolled.isEmpty) {
        return LockMethod.passcode;
      }
      return switch (platform) {
        TargetPlatform.iOS || TargetPlatform.macOS =>
          enrolled.contains(BiometricType.face)
              ? LockMethod.faceId
              : LockMethod.touchId,
        TargetPlatform.android => await _androidKind(),
        _ => LockMethod.passcode,
      };
    } on Exception {
      return null;
    }
  }

  /// Android names no kind of biometrics: the sensors of the phone tell.
  Future<LockMethod> _androidKind() async {
    try {
      final Map<Object?, Object?>? kinds = await _channel
          .invokeMapMethod<Object?, Object?>('biometricKinds');
      final bool finger = kinds?['fingerprint'] == true;
      final bool face = kinds?['face'] == true;
      if (finger && !face) {
        return LockMethod.fingerprint;
      }
      if (face && !finger) {
        return LockMethod.face;
      }
    } on Exception {
      // Named in general below.
    }
    return LockMethod.biometrics;
  }

  @override
  Future<UnlockResult> unlock(UnlockTexts texts) async {
    try {
      final bool ok = await _auth.authenticate(
        localizedReason: texts.reason,
        authMessages: <AuthMessages>[
          AndroidAuthMessages(signInTitle: texts.title),
        ],
        // A face unlocks at once, without a second tap.
        sensitiveTransaction: false,
      );
      return ok ? UnlockResult.unlocked : UnlockResult.failed;
    } on LocalAuthException catch (e) {
      return switch (e.code) {
        LocalAuthExceptionCode.userCanceled ||
        LocalAuthExceptionCode.systemCanceled ||
        LocalAuthExceptionCode.timeout ||
        LocalAuthExceptionCode.authInProgress ||
        LocalAuthExceptionCode.userRequestedFallback ||
        LocalAuthExceptionCode.uiUnavailable => UnlockResult.cancelled,
        LocalAuthExceptionCode.temporaryLockout ||
        LocalAuthExceptionCode.biometricLockout => UnlockResult.lockedOut,
        LocalAuthExceptionCode.noCredentialsSet => UnlockResult.unavailable,
        _ => UnlockResult.failed,
      };
    } on PlatformException {
      return UnlockResult.failed;
    }
  }
}
