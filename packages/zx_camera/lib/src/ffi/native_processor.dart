import 'dart:ffi';
import 'dart:typed_data';

import 'package:meta/meta.dart';

import '../camera/camera.dart';
import '../camera/camera_exception.dart';
import '../core/core.dart';
import '../frames/frame.dart';
import '../frames/frame_geometry.dart';
import '../frames/frame_task.dart';
import 'bindings.g.dart' show zxc_processor;
import 'core_native.dart';
import 'frame_native.dart';
import 'task_native.dart';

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

  @override
  String toString() =>
      'ZxNativeResult(${bytes.length} bytes, frame $sequence at $time, '
      '$geometry)';
}

/// An error that a native processor reported with `fail`.
@immutable
final class ZxNativeException implements Exception {
  /// Creates an exception.
  const ZxNativeException(this.message);

  /// What the processor said.
  final String message;

  @override
  bool operator ==(Object other) =>
      other is ZxNativeException && other.message == message;

  @override
  int get hashCode => message.hashCode;

  @override
  String toString() => 'ZxNativeException: $message';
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
  /// ends, or here if this throws: but for one that was added before and has
  /// not been destroyed yet, which stays that of its task. Each result is
  /// turned by [decode] into what [ZxFrameTask.results] emits; `null` emits
  /// nothing, an error is emitted as one, and so is a [ZxNativeException] for
  /// what the processor reports with `fail`.
  ///
  /// Throws:
  ///
  ///  * an [ArgumentError] if it is null, lacks functions or was added before,
  ///    or if [maxRate] is not a rate;
  ///  * a [ZxCameraException] with [ZxCameraErrorCode.unsupported] if it was
  ///    made for a version of the interface the camera does not support, and
  ///    with [ZxCameraErrorCode.failed] if there is no memory or thread for it;
  ///  * a [StateError] if the camera was disposed of.
  ZxFrameTask<R> addNativeProcessor<R extends Object>(
    Pointer<ZxcProcessor> processor, {
    required R? Function(ZxNativeResult result) decode,
    double? maxRate,
  }) {
    final native = processor.cast<zxc_processor>();
    final core = cameraCore(this) as CameraCoreImpl;
    try {
      checkRate(maxRate);
    } on ArgumentError {
      core.destroy(native);
      rethrow;
    }
    return ProcessorTask(
      core,
      native,
      (bytes, geometry, time, sequence) => decode(
        ZxNativeResult(
          bytes: bytes,
          geometry: geometry,
          time: time,
          sequence: sequence,
        ),
      ),
      ZxNativeException.new,
      maxRate,
    );
  }
}

/// A frame for native code.
extension ZxFrameNative on ZxFrame {
  /// The frame as native code sees it, valid as long as the frame is: to call
  /// your own C function on it from a processor in Dart.
  Pointer<ZxcFrame> get pointer => (this as NativeFrame).pointer.cast();
}

/// A plane for native code.
extension ZxPlaneNative on ZxPlane {
  /// The first byte of the plane, valid as long as the frame is. Throws a
  /// [StateError] if the plane is not one of a frame.
  Pointer<Uint8> get pointer => switch (this) {
    final NativePlane plane => plane.pointer,
    _ => throw StateError('The plane is not one of a frame.'),
  };
}
