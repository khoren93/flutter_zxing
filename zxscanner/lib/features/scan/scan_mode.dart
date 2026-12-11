import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/settings.dart';

/// What the camera does with the codes it finds.
enum ScanMode {
  /// One code at a time, with its result.
  single,

  /// Every code into a list with counts; Done saves the list to History.
  batch,

  /// Guests at the door, against a folder of History as the list.
  checkIn,
}

/// The camera's mode. Kept between launches.
final NotifierProvider<ScanModeNotifier, ScanMode> scanModeProvider =
    NotifierProvider<ScanModeNotifier, ScanMode>(ScanModeNotifier.new);

/// Holds the camera's [ScanMode].
class ScanModeNotifier extends StoredNotifier<ScanMode> {
  ScanModeNotifier() : super('scan.mode', ScanMode.single);

  @override
  ScanMode decode(Object json) => enumByName(ScanMode.values, json);

  @override
  Object encode(ScanMode value) => value.name;

  /// Switches to [mode].
  void choose(ScanMode mode) => save(mode);
}
