import 'dart:typed_data';

import 'package:zx_camera/zx_camera.dart';

/// A gray frame of one value.
ZxFrame grayFrame(
  int value, {
  int width = 4,
  int height = 2,
  int rotation = 0,
}) => ZxFrame(
  format: ZxPixelFormat.gray,
  geometry: ZxFrameGeometry(width: width, height: height, rotation: rotation),
  planes: [
    ZxPlane(
      bytes: Uint8List(width * height)..fillRange(0, width * height, value),
      width: width,
      height: height,
      bytesPerRow: width,
    ),
  ],
);

/// A gray frame whose pixel at (x, y) is `16 * y + x`.
ZxFrame patternFrame({
  int width = 16,
  int height = 8,
  int rotation = 0,
  bool mirrored = false,
}) => ZxFrame(
  format: ZxPixelFormat.gray,
  geometry: ZxFrameGeometry(
    width: width,
    height: height,
    rotation: rotation,
    mirrored: mirrored,
  ),
  planes: [
    ZxPlane(
      bytes: Uint8List.fromList([
        for (var y = 0; y < height; y++)
          for (var x = 0; x < width; x++) 16 * y + x,
      ]),
      width: width,
      height: height,
      bytesPerRow: width,
    ),
  ],
  time: const Duration(seconds: 3),
  sequence: 5,
);

Future<void> until(bool Function() condition) async {
  while (!condition()) {
    await Future<void>.delayed(const Duration(milliseconds: 1));
  }
}

/// Time for what should not happen.
Future<void> aWhile() => Future<void>.delayed(const Duration(milliseconds: 50));
