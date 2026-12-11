import 'dart:typed_data';

import '../screen_area.dart';

/// Browsers cannot select an area of the screen.
Future<Uint8List?> pickScreenArea() async =>
    throw const ScreenAreaUnavailable();
