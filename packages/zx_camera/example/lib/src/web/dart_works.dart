// native/works.c in Dart, line for line: the pixel work on the web, where
// there is no C. The same code for both camera plugins.
import 'dart:typed_data';

import '../works.dart';

/// A YUV 4:2:0 picture, or Y alone.
final class YuvPicture {
  /// Creates a picture of the given planes.
  const YuvPicture({
    required this.y,
    required this.width,
    required this.height,
    required this.yStride,
    this.u,
    this.v,
    this.uvStride = 0,
    this.uvStep = 0,
  });

  final Uint8List y;
  final Uint8List? u;
  final Uint8List? v;
  final int width;
  final int height;
  final int yStride;
  final int uvStride;
  final int uvStep;
}

/// The pixel works, keeping their output from frame to frame.
final class DartWorks {
  Uint8List _out = Uint8List(0);
  Uint8List _gray = Uint8List(0);

  // The last result, of either plugin's side: the app shows it.
  static int _lastWork = -1;
  static double _last = 0;

  /// The last result of [work], on either side; null before the first.
  static double? last(Work work) => _lastWork == work.code ? _last : null;

  Uint8List _room(int size) =>
      _out.length >= size ? _out : _out = Uint8List(size);

  /// Does [work] on [picture].
  double run(Work work, YuvPicture picture) {
    final result = switch (work) {
      Work.brightness => _brightness(picture),
      Work.edges => _edges(picture),
      Work.blur => _blur(picture),
      Work.rgba => _rgba(picture),
      _ => 0.0,
    };
    _last = result;
    _lastWork = work.code;
    return result;
  }

  /// Does [work] on a picture of four bytes a pixel, RGBA or, if [bgra], BGRA:
  /// [Work.rgba] makes RGBA of it, the others take its gray first, as they
  /// would from YUV.
  double runPacked(
    Work work,
    Uint8List bytes,
    int width,
    int height,
    int stride, {
    bool bgra = false,
  }) {
    if (work == Work.rgba) {
      final result = _rgbaOfPacked(bytes, width, height, stride, bgra);
      _last = result;
      _lastWork = work.code;
      return result;
    }
    return run(work, grayOf(bytes, width, height, stride, bgra: bgra));
  }

  /// The gray (Y, BT.601 video range) of a picture of four bytes a pixel.
  YuvPicture grayOf(
    Uint8List bytes,
    int width,
    int height,
    int stride, {
    bool bgra = false,
  }) {
    final size = width * height;
    final gray = _gray.length >= size ? _gray : _gray = Uint8List(size);
    final r = bgra ? 2 : 0;
    final b = bgra ? 0 : 2;
    for (var y = 0; y < height; y++) {
      var i = y * stride;
      var o = y * width;
      for (var x = 0; x < width; x++, i += 4, o++) {
        gray[o] =
            ((66 * bytes[i + r] +
                    129 * bytes[i + 1] +
                    25 * bytes[i + b] +
                    128) >>
                8) +
            16;
      }
    }
    return YuvPicture(y: gray, width: width, height: height, yStride: width);
  }

  static double _brightness(YuvPicture image) {
    final y = image.y;
    var sum = 0;
    for (var row = 0; row < image.height; row++) {
      final start = row * image.yStride;
      final end = start + image.width;
      for (var i = start; i < end; i++) {
        sum += y[i];
      }
    }
    return sum / (image.width * image.height) / 255;
  }

  // Sobel: how strong the edge is at every pixel; the share of strong ones.
  double _edges(YuvPicture image) {
    final w = image.width;
    final h = image.height;
    final s = image.yStride;
    final p = image.y;
    if (w < 3 || h < 3) return 0;
    final out = _room(w * h);
    var strong = 0;
    for (var y = 1; y < h - 1; y++) {
      final up = (y - 1) * s;
      final mid = up + s;
      final down = mid + s;
      final row = y * w;
      for (var x = 1; x < w - 1; x++) {
        final gx =
            (p[up + x + 1] + 2 * p[mid + x + 1] + p[down + x + 1]) -
            (p[up + x - 1] + 2 * p[mid + x - 1] + p[down + x - 1]);
        final gy =
            (p[down + x - 1] + 2 * p[down + x] + p[down + x + 1]) -
            (p[up + x - 1] + 2 * p[up + x] + p[up + x + 1]);
        var m = gx.abs() + gy.abs();
        if (m > 255) m = 255;
        out[row + x] = m;
        if (m > 64) strong++;
      }
    }
    return strong / ((w - 2) * (h - 2));
  }

  // A 3×3 Gaussian blur, 1 2 1 each way; the mean of the result.
  double _blur(YuvPicture image) {
    final w = image.width;
    final h = image.height;
    final s = image.yStride;
    final p = image.y;
    if (w < 3 || h < 3) return 0;
    final out = _room(w * h);
    var sum = 0;
    for (var y = 1; y < h - 1; y++) {
      final up = (y - 1) * s;
      final mid = up + s;
      final down = mid + s;
      final row = y * w;
      for (var x = 1; x < w - 1; x++) {
        final v =
            p[up + x - 1] +
            2 * p[up + x] +
            p[up + x + 1] +
            2 * (p[mid + x - 1] + 2 * p[mid + x] + p[mid + x + 1]) +
            p[down + x - 1] +
            2 * p[down + x] +
            p[down + x + 1];
        final blurred = (v + 8) >> 4;
        out[row + x] = blurred;
        sum += blurred;
      }
    }
    return sum / ((w - 2) * (h - 2)) / 255;
  }

  static int _clamp(int v) => v < 0 ? 0 : (v > 255 ? 255 : v);

  // YUV 4:2:0 to RGBA, BT.601 video range.
  double _rgba(YuvPicture image) {
    final w = image.width;
    final h = image.height;
    final ys = image.y;
    final us = image.u;
    final vs = image.v;
    final out = _room(w * h * 4);
    for (var y = 0; y < h; y++) {
      final yRow = y * image.yStride;
      final uvRow = (y >> 1) * image.uvStride;
      final row = y * w * 4;
      for (var x = 0; x < w; x++) {
        final c = 298 * (ys[yRow + x] - 16);
        final uv = uvRow + (x >> 1) * image.uvStep;
        // Gray alone, as from the fake cameras of the tests: no color.
        final d = us == null ? 0 : us[uv] - 128;
        final e = vs == null ? 0 : vs[uv] - 128;
        final o = row + x * 4;
        out[o] = _clamp((c + 409 * e + 128) >> 8);
        out[o + 1] = _clamp((c - 100 * d - 208 * e + 128) >> 8);
        out[o + 2] = _clamp((c + 516 * d + 128) >> 8);
        out[o + 3] = 255;
      }
    }
    final middle = ((h ~/ 2) * w + w ~/ 2) * 4;
    return (out[middle] + out[middle + 1] + out[middle + 2]) / (3 * 255);
  }

  // RGBA already, or BGRA: the RGBA of it, as the work of YUV makes.
  double _rgbaOfPacked(Uint8List bytes, int w, int h, int stride, bool bgra) {
    final out = _room(w * h * 4);
    if (!bgra) {
      for (var y = 0; y < h; y++) {
        out.setRange(y * w * 4, (y + 1) * w * 4, bytes, y * stride);
      }
    } else {
      for (var y = 0; y < h; y++) {
        var i = y * stride;
        var o = y * w * 4;
        for (var x = 0; x < w; x++, i += 4, o += 4) {
          out[o] = bytes[i + 2];
          out[o + 1] = bytes[i + 1];
          out[o + 2] = bytes[i];
          out[o + 3] = 255;
        }
      }
    }
    final middle = ((h ~/ 2) * w + w ~/ 2) * 4;
    return (out[middle] + out[middle + 1] + out[middle + 2]) / (3 * 255);
  }
}
