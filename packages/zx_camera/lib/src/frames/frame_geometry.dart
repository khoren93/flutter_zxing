import 'dart:ui' show Offset, Rect, Size;

import 'package:meta/meta.dart';

/// Where the pixels of a frame or an image are in the picture the preview
/// shows.
///
/// There are three coordinate spaces:
///
///  * *pixels* of a frame or an image, from its top left corner;
///  * the *picture*: what the preview shows, upright and mirrored like it, in
///    fractions from (0, 0), the top left, to (1, 1), the bottom right;
///  * the *view*: logical pixels of the preview widget, see `ZxPreviewLayout`.
///
/// A geometry goes with everything made of a frame: crop it, scale it, turn it
/// upright, and [toPicture] still finds the place of a pixel in the picture.
/// It can be sent between isolates with the results.
@immutable
final class ZxFrameGeometry {
  /// Creates a geometry. [rotation] is 0, 90, 180 or 270.
  const ZxFrameGeometry({
    required this.width,
    required this.height,
    this.rotation = 0,
    this.mirrored = false,
    this.region = const Rect.fromLTWH(0, 0, 1, 1),
  }) : assert(width > 0 && height > 0, 'the size is positive'),
       assert(
         rotation == 0 || rotation == 90 || rotation == 180 || rotation == 270,
         'rotation is 0, 90, 180 or 270',
       );

  /// Width in pixels.
  final int width;

  /// Height in pixels.
  final int height;

  /// Degrees to turn the pixels clockwise to make them upright on the screen.
  final int rotation;

  /// Whether the preview mirrors the upright picture left to right, as it does
  /// for a front camera. The pixels themselves are never mirrored.
  final bool mirrored;

  /// The part of the whole frame that the pixels show, in fractions of it and
  /// in the orientation of the pixels: all of it unless they were cropped.
  final Rect region;

  /// Size of the pixels.
  Size get size => Size(width.toDouble(), height.toDouble());

  /// Size of the pixels turned upright.
  Size get uprightSize => rotation % 180 == 0 ? size : size.flipped;

  /// The place of a pixel in the picture.
  Offset toPicture(Offset pixel) {
    final upright = _turn(
      Offset(
        region.left + pixel.dx / width * region.width,
        region.top + pixel.dy / height * region.height,
      ),
      rotation,
    );
    return mirrored ? Offset(1 - upright.dx, upright.dy) : upright;
  }

  /// The pixel at a place of the picture, outside of the pixels if it was
  /// cropped away.
  Offset fromPicture(Offset point) {
    final upright = mirrored ? Offset(1 - point.dx, point.dy) : point;
    final whole = _turn(upright, (360 - rotation) % 360);
    return Offset(
      (whole.dx - region.left) / region.width * width,
      (whole.dy - region.top) / region.height * height,
    );
  }

  /// The place of a rectangle of pixels in the picture.
  Rect rectToPicture(Rect pixels) =>
      Rect.fromPoints(toPicture(pixels.topLeft), toPicture(pixels.bottomRight));

  /// The pixels at a rectangle of the picture.
  Rect rectFromPicture(Rect rect) =>
      Rect.fromPoints(fromPicture(rect.topLeft), fromPicture(rect.bottomRight));

  /// The geometry of the [pixels] cut out of these. Grown to even coordinates,
  /// as YUV 4:2:0 needs, and cut to the size; throws an [ArgumentError] if
  /// nothing is left.
  ZxFrameGeometry cropped(Rect pixels) {
    final part = evenPixels(this, pixels);
    if (part == null) {
      throw ArgumentError.value(pixels, 'pixels', 'outside of $size');
    }
    return ZxFrameGeometry(
      width: part.width.round(),
      height: part.height.round(),
      rotation: rotation,
      mirrored: mirrored,
      region: Rect.fromLTWH(
        region.left + part.left / width * region.width,
        region.top + part.top / height * region.height,
        part.width / width * region.width,
        part.height / height * region.height,
      ),
    );
  }

  /// The geometry of these pixels scaled to [width] x [height].
  ZxFrameGeometry scaled(int width, int height) => ZxFrameGeometry(
    width: width,
    height: height,
    rotation: rotation,
    mirrored: mirrored,
    region: region,
  );

  /// The geometry of these pixels turned upright.
  ZxFrameGeometry upright() {
    final upright = uprightSize;
    return ZxFrameGeometry(
      width: upright.width.round(),
      height: upright.height.round(),
      mirrored: mirrored,
      region: Rect.fromPoints(
        _turn(region.topLeft, rotation),
        _turn(region.bottomRight, rotation),
      ),
    );
  }

  /// Turns a point of the unit square clockwise.
  static Offset _turn(Offset p, int degrees) => switch (degrees) {
    90 => Offset(1 - p.dy, p.dx),
    180 => Offset(1 - p.dx, 1 - p.dy),
    270 => Offset(p.dy, 1 - p.dx),
    _ => p,
  };

  @override
  bool operator ==(Object other) =>
      other is ZxFrameGeometry &&
      other.width == width &&
      other.height == height &&
      other.rotation == rotation &&
      other.mirrored == mirrored &&
      other.region == region;

  @override
  int get hashCode => Object.hash(width, height, rotation, mirrored, region);

  @override
  String toString() =>
      'ZxFrameGeometry(${width}x$height, rotation: $rotation, '
      'mirrored: $mirrored, region: $region)';
}

/// [pixels] of a frame as they are cropped: grown to even coordinates and cut
/// to its size; `null` if nothing is left.
Rect? evenPixels(ZxFrameGeometry geometry, Rect pixels) {
  if (!pixels.isFinite || pixels.isEmpty) {
    return null;
  }
  final part = Rect.fromLTRB(
    (pixels.left / 2).floor() * 2,
    (pixels.top / 2).floor() * 2,
    (pixels.right / 2).ceil() * 2,
    (pixels.bottom / 2).ceil() * 2,
  ).intersect(Offset.zero & geometry.size);
  return part.isEmpty ? null : part;
}
