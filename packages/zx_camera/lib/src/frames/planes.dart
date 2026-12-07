import 'dart:math';

import '../core/core.dart';
import 'frame.dart';
import 'frame_geometry.dart';
import 'pixel_format.dart';

/// Whether the pixels of [format] are 4 bytes in one plane.
bool isPacked(ZxPixelFormat format) =>
    format == ZxPixelFormat.rgba || format == ZxPixelFormat.bgra;

/// Bytes from the first pixel of a plane to its last.
int plainLength(ZxPlane plane) =>
    (plane.height - 1) * plane.bytesPerRow +
    (plane.width - 1) * plane.bytesPerPixel +
    1;

/// The bytes of a plane: to the end of its last pixel.
int planeLength(ZxPixelFormat format, ZxPlane plane) =>
    plainLength(plane) + (isPacked(format) ? 3 : 0);

/// Throws an [ArgumentError] if [planes] are not those of [format].
void checkPlanes(
  ZxPixelFormat format,
  ZxFrameGeometry geometry,
  List<ZxPlane> planes,
) {
  final count = switch (format) {
    ZxPixelFormat.rgb => throw ArgumentError.value(
      format,
      'format',
      'only images come in it',
    ),
    ZxPixelFormat.gray || ZxPixelFormat.rgba || ZxPixelFormat.bgra => 1,
    _ => 3,
  };
  if (planes.length != count) {
    throw ArgumentError.value(
      planes.length,
      'planes',
      '${format.name} has $count',
    );
  }
  if (max(geometry.width, geometry.height) > ImageRequest.maxImageSide) {
    throw ArgumentError.value(geometry, 'geometry', 'too large');
  }
  if (geometry.region != ImageRequest.wholePicture) {
    throw ArgumentError.value(geometry, 'geometry', 'not a whole frame');
  }
  for (final (i, plane) in planes.indexed) {
    final half = i == 0 ? 1 : 2;
    final width = (geometry.width + half - 1) ~/ half;
    final height = (geometry.height + half - 1) ~/ half;
    final step = switch (format) {
      ZxPixelFormat.rgba || ZxPixelFormat.bgra => 4,
      ZxPixelFormat.nv12 || ZxPixelFormat.nv21 when i > 0 => 2,
      ZxPixelFormat.yuv420 => null,
      _ => 1,
    };
    void check(bool condition, String message) {
      if (!condition) {
        throw ArgumentError.value(planes, 'planes', 'plane $i: $message');
      }
    }

    check(
      plane.width == width && plane.height == height,
      '${plane.width}x${plane.height}, not ${width}x$height',
    );
    check(
      plane.bytesPerPixel >= 1 && (step == null || plane.bytesPerPixel == step),
      '${plane.bytesPerPixel} bytes per pixel',
    );
    // The pixels of a row do not reach into the next one.
    check(
      plane.bytesPerRow >=
          (width - 1) * plane.bytesPerPixel + (isPacked(format) ? 4 : 1),
      '${plane.bytesPerRow} bytes per row',
    );
    final length = planeLength(format, plane);
    check(
      plane.bytes.length >= length,
      '${plane.bytes.length} bytes, not $length',
    );
  }
  if (format == ZxPixelFormat.nv12 || format == ZxPixelFormat.nv21) {
    if (planes[1].bytesPerRow != planes[2].bytesPerRow) {
      throw ArgumentError.value(planes, 'planes', 'U and V are not alike');
    }
  }
}

/// Images as the core takes and gives them.
