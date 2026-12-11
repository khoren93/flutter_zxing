import 'package:flutter_riverpod/flutter_riverpod.dart';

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

/// [ScreenBrightness] that does nothing: no system brings it yet. The
/// native parts (UIScreen.brightness, WindowManager attributes) come with
/// the platform work.
class NoScreenBrightness implements ScreenBrightness {
  const NoScreenBrightness();

  @override
  bool get canRaise => false;

  @override
  Future<void> raise() async {}

  @override
  Future<void> restore() async {}
}

/// The app's [ScreenBrightness]; tests override it.
final Provider<ScreenBrightness> screenBrightnessProvider =
    Provider<ScreenBrightness>((Ref ref) => const NoScreenBrightness());
