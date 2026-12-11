import 'package:zxscanner/platform/device_lock.dart';

/// [DeviceLock] whose method and answers a test sets.
class FakeDeviceLock implements DeviceLock {
  FakeDeviceLock({
    this.supported = true,
    this.lockMethod = LockMethod.faceId,
    this.answer = UnlockResult.cancelled,
  });

  @override
  bool supported;

  /// What [method] gives; `null` for a device that cannot check its owner.
  LockMethod? lockMethod;

  /// How each unlock ends.
  UnlockResult answer;

  /// How many times the system's prompt was asked for.
  int asked = 0;

  /// The texts of the last prompt.
  UnlockTexts? lastTexts;

  @override
  Future<LockMethod?> method() async => supported ? lockMethod : null;

  @override
  Future<UnlockResult> unlock(UnlockTexts texts) async {
    asked++;
    lastTexts = texts;
    return answer;
  }
}
