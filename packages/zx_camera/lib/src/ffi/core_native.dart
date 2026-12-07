import 'dart:async';
import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';

import '../camera/camera_exception.dart';
import '../camera/camera_state.dart';
import '../core/core.dart';
import '../frames/frame.dart';
import '../frames/frame_geometry.dart';
import '../frames/frame_processor.dart';
import '../frames/frame_task.dart';
import '../frames/image.dart';
import '../frames/native_result.dart';
import '../frames/pixel_format.dart';
import '../frames/wasm_module.dart';
import 'bindings.g.dart';
import 'frame_native.dart';
import 'task_isolate.dart';
import 'task_native.dart';

/// The core in native code: see `src/zxc.h`.
final class CameraCoreImpl implements CameraCore, Finalizable {
  /// Creates a camera in the core.
  CameraCoreImpl() : _pointer = _create() {
    _finalizer.attach(this, _pointer.cast());
  }

  static final NativeFinalizer _finalizer = NativeFinalizer(
    addresses.zxc_camera_release.cast(),
  );

  static Pointer<zxc_camera> _create() =>
      _checked(zxc_camera_create(NativeApi.postCObject.cast()));

  static Pointer<T> _checked<T extends NativeType>(Pointer<T> pointer) =>
      pointer == nullptr ? throw const OutOfMemoryError() : pointer;

  final Pointer<zxc_camera> _pointer;

  /// Those that have not ended.
  final Set<NativeTask<Object>> tasks = {};

  final ValueNotifier<bool> _wantsFrames = ValueNotifier(false);

  @override
  ValueListenable<bool> get wantsFrames => _wantsFrames;

  /// A task began, ended, or was turned on or off.
  void tasksChanged() =>
      _wantsFrames.value = tasks.any((task) => task.enabled && !task.cancelled);

  /// Creates a task, whose messages go to [port].
  Pointer<zxc_task> createTask(int port) =>
      _checked(zxc_task_create(_pointer, port));

  /// Destroys a processor that is not run, unless it is that of a task.
  void destroy(Pointer<zxc_processor> processor) {
    final task = createTask(0);
    zxc_task_cancel(task);
    zxc_task_run(task, processor);
    zxc_task_release(task);
  }

  @override
  ZxCameraStats get stats => using((arena) {
    final stats = arena<zxc_camera_stats>();
    zxc_camera_get_stats(_pointer, stats);
    return ZxCameraStats(
      delivered: stats.ref.delivered,
      lost: stats.ref.lost,
      held: stats.ref.held,
      frameRate: stats.ref.frame_rate,
    );
  });

  @override
  int createSession() => _checked(zxc_session_create(_pointer)).address;

  @override
  ZxFrameTask<R> addProcessor<R extends Object>(
    ZxFrameProcessor<R> Function() create,
    double? maxRate,
  ) => IsolateTask(this, create, maxRate);

  @override
  ZxFrameTask<R> addWasmProcessor<R extends Object>(
    ZxWasmModule module,
    String create,
    R? Function(ZxNativeResult result) decode,
    double? maxRate,
  ) => throw const ZxCameraException(
    ZxCameraErrorCode.unsupported,
    'WebAssembly processors are for the web: natively, addNativeProcessor '
    'runs the same C',
  );

  @override
  Stream<ZxImage> images(ImageRequest request, double? maxRate) {
    ImageTask? task;
    late final StreamController<ZxImage> controller;
    controller = StreamController(
      sync: true,
      onListen: () {
        try {
          final images = task = ImageTask(this, request, maxRate);
          images.results.listen(
            controller.add,
            onError: controller.addError,
            onDone: controller.close,
          );
        } on Object catch (error, stackTrace) {
          controller.addError(error, stackTrace);
          unawaited(controller.close());
        }
      },
      onPause: () => task?.hold(),
      onResume: () => task?.resume(),
      onCancel: () => task?.cancel(),
    );
    return controller.stream;
  }

  @override
  void dispose() {
    for (final task in tasks.toList()) {
      unawaited(task.cancel());
    }
    zxc_camera_dispose(_pointer);
  }
}

Pointer<zxc_session> _session(int address) => Pointer.fromAddress(address);

/// See `core.dart`.
Duration coreNow() => durationOfNative(zxc_now());

/// See `core.dart`.
int platformFunctions() => zxc_platform_functions().address;

/// See `core.dart`.
void endSession(int session) => zxc_session_end(_session(session));

/// See `core.dart`.
void submitCopy(int session, ZxFrame frame) =>
    zxc_session_submit_copy(_session(session), (frame as NativeFrame).pointer);

/// See `core.dart`.
void startSession(int session) =>
    zxc_session_start(_session(session), ZXC_MAX_FRAMES);

/// See `core.dart`.
void stopSession(int session) => zxc_session_stop(_session(session));

/// See `core.dart`.
ZxFrame createFrame({
  required ZxPixelFormat format,
  required ZxFrameGeometry geometry,
  required List<ZxPlane> planes,
  required ZxColorMatrix colorMatrix,
  required bool fullRange,
  required Duration time,
  required int sequence,
}) => NativeFrame.copied(
  format: format,
  geometry: geometry,
  planes: planes,
  colorMatrix: colorMatrix,
  fullRange: fullRange,
  time: time,
  sequence: sequence,
);
