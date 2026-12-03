import 'dart:ffi';
import 'dart:typed_data';

import 'package:meta/meta.dart';

import '../camera/camera.dart';
import '../camera/camera_exception.dart';
import '../frames/frame.dart';
import '../frames/frame_geometry.dart';
import '../frames/frame_task.dart';

/// A `zxc_processor` of `zxc_processor.h`.
final class ZxcProcessor extends Opaque {}

/// A `zxc_frame` of `zxc_processor.h`.
final class ZxcFrame extends Opaque {}

/// What a native processor sent with `emit`.
@immutable
final class ZxNativeResult {
  /// Creates a result.
  const ZxNativeResult({
    required this.bytes,
    required this.geometry,
    this.time = Duration.zero,
    this.sequence = 0,
  });

  /// The data.
  final Uint8List bytes;

  /// Size of the frame it was sent for, and how it is shown.
  final ZxFrameGeometry geometry;

  /// When the frame was captured, on the clock of [ZxCamera.now].
  final Duration time;

  /// Number of the frame.
  final int sequence;
}

/// Processors in native code.
extension ZxCameraNative on ZxCamera {
  /// Runs a native [processor] on the frames, on a thread of its own: without
  /// copies, and with no work for Dart but the results it sends.
  ///
  /// Any package can have one, in C, C++, Rust or whatever makes C functions:
  /// `zxc_processor.h`, shipped in `src/include`, is all it takes. [processor]
  /// comes from a function of the package:
  ///
  /// ```dart
  /// @Native<Pointer<ZxcProcessor> Function()>()
  /// external Pointer<ZxcProcessor> edges_create();
  ///
  /// final task = camera.addNativeProcessor(
  ///   edges_create(),
  ///   decode: (result) => EdgeMap(result.bytes),
  /// );
  /// ```
  ///
  /// From here on it belongs to the camera, which destroys it when the task
  /// ends, or here if this throws. Each result is turned by [decode] into what
  /// [ZxFrameTask.results] emits; `null` emits nothing, an error is emitted as
  /// one.
  ///
  /// Throws a [ZxCameraException] with [ZxCameraErrorCode.unsupported] if it
  /// was made for a version of the interface the camera does not support, and
  /// an [ArgumentError] if it is null or was added before.
  ZxFrameTask<R> addNativeProcessor<R extends Object>(
    Pointer<ZxcProcessor> processor, {
    required R? Function(ZxNativeResult result) decode,
    double? maxRate,
  }) => throw UnimplementedError();
}

/// A frame for native code.
extension ZxFrameNative on ZxFrame {
  /// The frame as native code sees it, valid as long as the frame is: to call
  /// your own C function on it from a processor in Dart.
  Pointer<ZxcFrame> get pointer => throw UnimplementedError();
}

/// A plane for native code.
extension ZxPlaneNative on ZxPlane {
  /// The first byte of the plane, valid as long as the frame is.
  Pointer<Uint8> get pointer => throw UnimplementedError();
}
