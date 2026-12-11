import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'screen/screen_area.dart' as system;

/// An area of the screen the user selects, over any app: the system's own
/// selection (macOS `screencapture`, the Windows Snipping Tool, a
/// screenshot tool on Linux). Desktop systems only
/// ([Capabilities.canScanScreenArea]).
abstract interface class ScreenArea {
  /// Lets the user select an area and returns it as a picture; `null` when
  /// the user cancels. Throws [ScreenAreaUnavailable] where the system has
  /// no way to select one.
  Future<Uint8List?> pick();
}

/// The system cannot select an area of the screen: on Linux, no
/// screenshot tool is installed.
class ScreenAreaUnavailable implements Exception {
  const ScreenAreaUnavailable();
}

/// The system's selection.
class SystemScreenArea implements ScreenArea {
  const SystemScreenArea();

  @override
  Future<Uint8List?> pick() => system.pickScreenArea();
}

/// The screen area of this system; tests put a fake in its place.
final Provider<ScreenArea> screenAreaProvider = Provider<ScreenArea>(
  (Ref ref) => const SystemScreenArea(),
);
