import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the camera does with the codes it finds. Check-in comes with the
/// folders of History (C3).
enum ScanMode {
  /// One code at a time, with its result.
  single,

  /// Every code into a list with counts; Done saves the list to History.
  batch,
}

/// The camera's mode. Kept between launches in C3 (Settings).
final NotifierProvider<ScanModeNotifier, ScanMode> scanModeProvider =
    NotifierProvider<ScanModeNotifier, ScanMode>(ScanModeNotifier.new);

/// Holds the camera's [ScanMode].
class ScanModeNotifier extends Notifier<ScanMode> {
  @override
  ScanMode build() => ScanMode.single;

  /// Switches to [mode].
  void choose(ScanMode mode) => state = mode;
}
