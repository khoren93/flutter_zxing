import 'dart:ui' show Rect;

import 'package:flutter/foundation.dart';

import '../camera/camera_state.dart';
import '../frames/frame.dart';
import '../frames/frame_geometry.dart';
import '../frames/frame_processor.dart';
import '../frames/frame_task.dart';
import '../frames/image.dart';
import '../frames/native_result.dart';
import '../frames/pixel_format.dart';
import '../frames/wasm_module.dart';
import 'core_none.dart'
    if (dart.library.ffi) '../ffi/core_native.dart'
    if (dart.library.js_interop) '../web/core_web.dart'
    as core;

/// The core of a camera, which hands the frames of a platform to tasks: in
/// native code, and in the page on the web.
abstract interface class CameraCore {
  factory CameraCore() = core.CameraCoreImpl;

  /// The frames so far.
  ZxCameraStats get stats;

  /// Whether a task wants frames: one that is enabled and has not ended. The
  /// camera makes frames for the tasks only then.
  ValueListenable<bool> get wantsFrames;

  /// Creates a session, through which a platform submits frames, and returns
  /// its address.
  int createSession();

  /// Runs a processor in an isolate.
  ZxFrameTask<R> addProcessor<R extends Object>(
    ZxFrameProcessor<R> Function() create,
    double? maxRate,
  );

  /// Runs a processor of `zxc_processor.h` in WebAssembly, made by the export
  /// [create] of [module], in a worker of its own: on the web.
  ZxFrameTask<R> addWasmProcessor<R extends Object>(
    ZxWasmModule module,
    String create,
    R? Function(ZxNativeResult result) decode,
    double? maxRate,
  );

  /// A stream of images.
  Stream<ZxImage> images(ImageRequest request, double? maxRate);

  /// Cancels the tasks and takes no frames any more.
  void dispose();
}

/// The images to make of frames.
final class ImageRequest {
  /// Creates a request, or throws an [ArgumentError] if there is no such image.
  ImageRequest({
    required this.format,
    required this.crop,
    required this.width,
    required this.height,
    required this.upright,
  }) {
    if (format == ZxPixelFormat.yuv420) {
      throw ArgumentError.value(format, 'format', 'only frames come in it');
    }
    for (final (name, side) in [('width', width), ('height', height)]) {
      if (side != null) {
        RangeError.checkValueInInterval(side, 1, maxImageSide, name);
      }
    }
    if (!crop.isFinite || crop.intersect(wholePicture).isEmpty) {
      throw ArgumentError.value(crop, 'crop', 'outside of the picture');
    }
  }

  /// All of the picture.
  static const Rect wholePicture = Rect.fromLTWH(0, 0, 1, 1);

  /// The most pixels of a side.
  static const int maxImageSide = 16384;

  /// The layout of the pixels.
  final ZxPixelFormat format;

  /// The part of the picture, in fractions.
  final Rect crop;

  /// The width in pixels, or as the height tells.
  final int? width;

  /// The height in pixels, or as the width tells.
  final int? height;

  /// Whether the image is turned upright.
  final bool upright;
}

/// The time on the clock of frames.
Duration coreNow() => core.coreNow();

/// The address of the functions with which a platform submits frames, where it
/// does not link the core; otherwise 0.
int platformFunctions() => core.platformFunctions();

/// Ends a session that no platform took over.
void endSession(int session) => core.endSession(session);

/// Submits a copy of a frame.
void submitCopy(int session, ZxFrame frame) => core.submitCopy(session, frame);

/// Starts and stops a session, for platforms that are written in Dart.
void startSession(int session) => core.startSession(session);

/// See [startSession].
void stopSession(int session) => core.stopSession(session);

/// A frame of the pixels of planes.
ZxFrame createFrame({
  required ZxPixelFormat format,
  required ZxFrameGeometry geometry,
  required List<ZxPlane> planes,
  required ZxColorMatrix colorMatrix,
  required bool fullRange,
  required Duration time,
  required int sequence,
}) => core.createFrame(
  format: format,
  geometry: geometry,
  planes: planes,
  colorMatrix: colorMatrix,
  fullRange: fullRange,
  time: time,
  sequence: sequence,
);

/// Throws an [ArgumentError] if there is no such rate.
void checkRate(double? maxRate) {
  if (maxRate != null && !(maxRate > 0)) {
    throw ArgumentError.value(maxRate, 'maxRate', 'not positive');
  }
}
