import 'dart:typed_data';

import 'package:meta/meta.dart';

import 'frame_geometry.dart';
import 'pixel_format.dart';

/// A copy of a frame, or of a part of it, to keep as long as needed.
///
/// Made by `ZxCamera.images` and `ZxFrame.convert`.
@immutable
final class ZxImage {
  /// Creates an image.
  const ZxImage({
    required this.format,
    required this.geometry,
    required this.bytes,
    required this.bytesPerRow,
    this.colorMatrix = ZxColorMatrix.bt601,
    this.fullRange = true,
    this.time = Duration.zero,
    this.sequence = 0,
  });

  /// The layout of [bytes].
  final ZxPixelFormat format;

  /// Size of the image, and where it is in the picture.
  final ZxFrameGeometry geometry;

  /// The pixels, without gaps between rows. The planes of YUV formats follow
  /// one another.
  final Uint8List bytes;

  /// Bytes from a row to the next; of the Y plane in YUV formats.
  final int bytesPerRow;

  /// How the values of YUV formats become colors.
  final ZxColorMatrix colorMatrix;

  /// Whether YUV and gray values use all of 0 to 255, not the video range of 16
  /// to 235: as in the frame. True of an image in RGB, whose values always do.
  final bool fullRange;

  /// When the frame was captured, on the clock of `ZxCamera.now`.
  final Duration time;

  /// Number of the frame.
  final int sequence;

  /// Width in pixels.
  int get width => geometry.width;

  /// Height in pixels.
  int get height => geometry.height;

  @override
  String toString() => 'ZxImage(${width}x$height ${format.name}, #$sequence)';
}
