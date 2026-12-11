import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'system_channel.dart';

/// The screen's brightness while a code is shown full screen, so another
/// phone reads it in any light.
abstract interface class ScreenBrightness {
  /// Whether [raise] does anything here.
  bool get canRaise;

  /// Turns the screen to full brightness.
  Future<void> raise();

  /// Gives the screen back the brightness it had.
  Future<void> restore();
}

/// [ScreenBrightness] that does nothing: computers and browsers, where the
/// app does not touch the display's brightness.
class NoScreenBrightness implements ScreenBrightness {
  const NoScreenBrightness();

  @override
  bool get canRaise => false;

  @override
  Future<void> raise() async {}

  @override
  Future<void> restore() async {}
}

/// The brightness of phones and tablets, set by the runner: the window's
/// brightness on Android, the screen's on iOS (given back while the app is
/// away).
class SystemScreenBrightness implements ScreenBrightness {
  const SystemScreenBrightness({this._channel = systemChannel});

  final MethodChannel _channel;

  @override
  bool get canRaise => true;

  @override
  Future<void> raise() => _set(raise: true);

  @override
  Future<void> restore() => _set(raise: false);

  Future<void> _set({required bool raise}) async {
    try {
      await _channel.invokeMethod<void>('brightness', <String, Object?>{
        'raise': raise,
      });
    } on Exception {
      // The screen stays as it is.
    }
  }
}

/// The [ScreenBrightness] of [platform]; phones and tablets only.
ScreenBrightness screenBrightnessFor(TargetPlatform platform, {bool? isWeb}) =>
    !(isWeb ?? kIsWeb) &&
        (platform == TargetPlatform.android || platform == TargetPlatform.iOS)
    ? const SystemScreenBrightness()
    : const NoScreenBrightness();

/// The app's [ScreenBrightness]; tests override it.
final Provider<ScreenBrightness> screenBrightnessProvider =
    Provider<ScreenBrightness>(
      (Ref ref) => screenBrightnessFor(defaultTargetPlatform),
    );
