import 'package:zxscanner/platform/screen_brightness.dart';

/// [ScreenBrightness] that records whether the screen is raised.
class FakeScreenBrightness implements ScreenBrightness {
  /// Whether the screen is at full brightness now.
  bool raised = false;

  /// Every call, in order: `raise` or `restore`.
  final List<String> calls = <String>[];

  @override
  bool get canRaise => true;

  @override
  Future<void> raise() async {
    calls.add('raise');
    raised = true;
  }

  @override
  Future<void> restore() async {
    calls.add('restore');
    raised = false;
  }
}
