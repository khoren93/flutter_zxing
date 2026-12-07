import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:meta/meta.dart';

import '../core/core.dart';
import 'finalizable_none.dart' if (dart.library.ffi) 'dart:ffi';
import 'frame_geometry.dart';
import 'image.dart';
import 'pixel_format.dart';

/// A camera frame, where it is in memory: nothing is copied.
///
/// Valid until the processing function it was given to completes, its future
/// included. Afterwards the memory belongs to the camera again: whatever reads
/// it or tells where it is throws a [StateError], as [format], [planes],
/// [crop] and [convert] do, and a [ZxPlane.bytes] kept from it shows another
/// frame, or crashes. Only the [geometry], and with it the size, stay known.
/// Keep a [convert]ed copy instead.
///
/// Frames come as the sensor delivers them, usually landscape, and never
/// mirrored; [geometry] tells how they are shown.
abstract base class ZxFrame implements Finalizable {
  /// Creates a frame of your own pixels, to test a processor without a camera.
  ///
  /// The pixels are copied, and stay valid, and so does every part cropped from
  /// it for as long as it lives: make another one for a long run of crops.
  /// Throws an [ArgumentError] if the planes are not those of the format.
  factory ZxFrame({
    required ZxPixelFormat format,
    required ZxFrameGeometry geometry,
    required List<ZxPlane> planes,
    ZxColorMatrix colorMatrix = ZxColorMatrix.bt601,
    bool fullRange = true,
    Duration time = Duration.zero,
    int sequence = 0,
  }) => createFrame(
    format: format,
    geometry: geometry,
    planes: planes,
    colorMatrix: colorMatrix,
    fullRange: fullRange,
    time: time,
    sequence: sequence,
  );

  /// For the frames of this package.
  @internal
  ZxFrame.base();

  /// The layout of the pixels.
  ZxPixelFormat get format;

  /// Size of the frame, and how it is shown.
  ZxFrameGeometry get geometry;

  /// Width in pixels.
  int get width => geometry.width;

  /// Height in pixels.
  int get height => geometry.height;

  /// The planes: Y, U and V in this order for every YUV format, one for the
  /// others.
  ///
  /// The U and V planes of [ZxPixelFormat.nv12] and [ZxPixelFormat.nv21] are
  /// the same interleaved memory, one byte apart.
  List<ZxPlane> get planes;

  /// How YUV values become colors.
  ZxColorMatrix get colorMatrix;

  /// Whether YUV values use all of 0 to 255, not the video range of 16 to 235.
  bool get fullRange;

  /// When the frame was captured, on the clock of `ZxCamera.now`.
  Duration get time;

  /// Number of the frame: counts all frames of the camera, also those skipped.
  int get sequence;

  /// The part of the frame inside [pixels], without a copy, with the geometry
  /// of [ZxFrameGeometry.cropped]. Crops to a window on the screen with
  /// `geometry.rectFromPicture(window)`.
  ZxFrame crop(Rect pixels);

  /// A copy in [format], turned [upright] if asked, then scaled to [width] x
  /// [height] if given; if only one is, the other keeps the shape. [crop] first
  /// to convert only a part.
  ///
  /// Runs in native code, in WebAssembly on the web, where it throws a
  /// [StateError] for the moment it takes to load after the app has started.
  /// [format] is any but [ZxPixelFormat.yuv420]. Throws
  /// an [ArgumentError] if the image would have a side of more than 16384
  /// pixels.
  ZxImage convert(
    ZxPixelFormat format, {
    int? width,
    int? height,
    bool upright = false,
  });
}

/// One plane of a [ZxFrame].
abstract base class ZxPlane implements Finalizable {
  /// Creates a plane of your own bytes, to test a processor without a camera.
  factory ZxPlane({
    required Uint8List bytes,
    required int width,
    required int height,
    required int bytesPerRow,
    int bytesPerPixel,
  }) = _BytesPlane;

  /// For the planes of this package.
  @internal
  ZxPlane.base();

  /// The bytes of the plane, not copied: see [ZxFrame] for how long they are
  /// valid.
  ///
  /// The value at (x, y) is `bytes[y * bytesPerRow + x * bytesPerPixel]`. The
  /// list ends with the last pixel: it may be shorter than
  /// `height * bytesPerRow`.
  Uint8List get bytes;

  /// Pixels in a row: half the frame's, rounded up, for U and V.
  int get width;

  /// Rows: half the frame's, rounded up, for U and V.
  int get height;

  /// Bytes from a row to the next.
  int get bytesPerRow;

  /// Bytes from a pixel to the next in a row.
  int get bytesPerPixel;
}

final class _BytesPlane extends ZxPlane {
  _BytesPlane({
    required this.bytes,
    required this.width,
    required this.height,
    required this.bytesPerRow,
    this.bytesPerPixel = 1,
  }) : super.base();

  @override
  final Uint8List bytes;

  @override
  final int width;

  @override
  final int height;

  @override
  final int bytesPerRow;

  @override
  final int bytesPerPixel;
}
