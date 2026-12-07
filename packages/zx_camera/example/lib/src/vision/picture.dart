// A frame as the real tasks see it: YUV 4:2:0 in native memory, where it is
// on zx_camera and in a copy on the camera plugin, with its geometry. The tasks
// are the same code on both sides; only this differs.
import 'dart:ffi' hide Size;
import 'dart:ui' show Offset, Size;

import 'package:dartcv4/dartcv.dart' as cv;
import 'package:ffi/ffi.dart';
import 'package:zx_camera/zx_camera.dart';

import '../native/works_native.dart';

/// One frame for a real task, valid while the task runs on it.
class Picture {
  /// A frame of [width] by [height] pixels: Y at [y], and U and V where the
  /// task needs colors.
  Picture({
    required this.y,
    this.u,
    this.v,
    required this.width,
    required this.height,
    required this.yStride,
    this.uvStride = 0,
    this.uvStep = 0,
    required this.geometry,
  });

  /// The planes, and how far apart their rows and pixels are.
  final Pointer<Uint8> y;
  final Pointer<Uint8>? u;
  final Pointer<Uint8>? v;
  final int width;
  final int height;
  final int yStride;
  final int uvStride;
  final int uvStep;

  /// Where its pixels are in the picture on the screen.
  final ZxFrameGeometry geometry;

  /// Y as OpenCV's gray picture, where it is: valid while the frame is.
  /// Dispose of it after use.
  cv.Mat gray() {
    // A Mat as wide as the stride, and the picture in it.
    final whole = cv.Mat.fromBuffer(
      height,
      yStride,
      cv.MatType.CV_8UC1,
      y.cast(),
    );
    final picture = whole.region(cv.Rect(0, 0, width, height));
    whole.dispose();
    return picture;
  }

  /// The place in the picture, in fractions of it, of a pixel of [gray] made
  /// [scale] times smaller.
  Offset toPicture(double x, double y, [double scale = 1]) =>
      geometry.toPicture(Offset(x * scale, y * scale));

  /// The place in the picture of a pixel at ([x], [y]) of an upright picture
  /// [width] by [height] pixels made of this frame by [Upright].
  Offset uprightToPicture(double x, double y, int width, int height) {
    final dx = x / width;
    return Offset(geometry.mirrored ? 1 - dx : dx, y / height);
  }

  /// Size of the picture upright, as the screen shows it.
  Size get uprightSize => geometry.uprightSize;
}

/// Makes small upright pictures of frames, in memory it keeps from frame to
/// frame: works.c does it, the same for both plugins.
class Upright {
  final Pointer<WorksImage> _image = calloc<WorksImage>();
  Pointer<Uint8> _out = nullptr;
  int _size = 0;

  /// [picture] turned upright, [width] pixels wide, gray or BGR. Valid until
  /// the next call; dispose of the Mat after use.
  cv.Mat of(Picture picture, int width, {bool color = false}) {
    final upright = picture.uprightSize;
    final height = (width * upright.height / upright.width).round();
    final channels = color ? 3 : 1;
    final size = width * height * channels;
    if (size > _size) {
      if (_out != nullptr) malloc.free(_out);
      _out = malloc<Uint8>(size);
      _size = size;
    }
    _image.ref
      ..y = picture.y
      ..u = picture.u ?? nullptr
      ..v = picture.v ?? nullptr
      ..width = picture.width
      ..height = picture.height
      ..yStride = picture.yStride
      ..uvStride = picture.uvStride
      ..uvStep = picture.uvStep;
    worksUpright(
      _image,
      picture.geometry.rotation,
      channels,
      _out,
      width,
      height,
    );
    return cv.Mat.fromBuffer(
      height,
      width,
      color ? cv.MatType.CV_8UC3 : cv.MatType.CV_8UC1,
      _out.cast(),
    );
  }

  /// Frees the memory.
  void dispose() {
    if (_out != nullptr) malloc.free(_out);
    calloc.free(_image);
  }
}
