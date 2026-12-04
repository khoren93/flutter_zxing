// What the showcase's processors do with frames: in Dart, in their own
// isolates, on small copies the native code makes.
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:zx_camera/zx_camera.dart';

/// A small gray picture: edges or a copy.
class GrayPicture {
  /// Creates a picture.
  const GrayPicture(this.width, this.height, this.bytes);

  /// Its size.
  final int width;
  final int height;

  /// A byte a pixel, row after row.
  final Uint8List bytes;
}

/// The edges of a frame, upright, 128 pixels wide: Sobel in Dart.
GrayPicture edgeMap(ZxFrame frame) {
  final small = frame.convert(ZxPixelFormat.gray, width: 128, upright: true);
  final w = small.width;
  final h = small.height;
  final src = small.bytes;
  final out = Uint8List(w * h);
  for (var y = 1; y < h - 1; y++) {
    for (var x = 1; x < w - 1; x++) {
      final i = y * w + x;
      final gx =
          (src[i - w + 1] + 2 * src[i + 1] + src[i + w + 1]) -
          (src[i - w - 1] + 2 * src[i - 1] + src[i + w - 1]);
      final gy =
          (src[i + w - 1] + 2 * src[i + w] + src[i + w + 1]) -
          (src[i - w - 1] + 2 * src[i - w] + src[i - w + 1]);
      final m = gx.abs() + gy.abs();
      out[i] = m > 255 ? 255 : m;
    }
  }
  return GrayPicture(w, h, out);
}

/// How much of the picture moved since the last frame, from 0 to 1.
final class MotionProcessor extends ZxFrameProcessor<double> {
  Uint8List? _last;

  @override
  double? process(ZxFrame frame) {
    final now = frame.convert(ZxPixelFormat.gray, width: 64, height: 48).bytes;
    final last = _last;
    _last = now;
    if (last == null || last.length != now.length) return null;
    var moved = 0;
    for (var i = 0; i < now.length; i++) {
      if ((now[i] - last[i]).abs() > 24) moved++;
    }
    return moved / now.length;
  }
}

/// The brightness of a part of the picture: the window it is sent, in
/// fractions of the picture, or all of it.
final class WindowBrightness extends ZxFrameProcessor<double> {
  Rect? _window;

  @override
  void receive(Object? message) => _window = message is Rect ? message : null;

  @override
  double? process(ZxFrame frame) {
    final window = _window;
    final part = window == null
        ? frame
        : frame.crop(frame.geometry.rectFromPicture(window));
    final y = part.planes.first;
    final bytes = y.bytes;
    var sum = 0;
    var count = 0;
    for (var row = 0; row < y.height; row += 4) {
      final start = row * y.bytesPerRow;
      for (var x = 0; x < y.width; x += 4) {
        sum += bytes[start + x * y.bytesPerPixel];
        count++;
      }
    }
    return count == 0 ? null : sum / count / 255;
  }
}
