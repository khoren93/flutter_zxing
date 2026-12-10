// The engine's processor on the frames of a zx_camera camera: in native code
// on native platforms, in WebAssembly on the web. See native/fzx_camera.h.
import 'package:zx_camera/zx_camera.dart';

import 'fzx_camera_task_stub.dart'
    if (dart.library.js_interop) 'fzx_camera_task_web.dart'
    if (dart.library.ffi) 'fzx_camera_task_native.dart'
    as platform;
import 'fzx_processor.dart';

/// Runs the engine's processor on [camera]'s frames, at most [maxRate] a
/// second. Its messages are those of `fzx_processor.dart`; until the first
/// settings it reads every format in the whole frame.
///
/// Throws a [StateError] if the engine was built for another version of
/// zx_camera's processors, and what `addNativeProcessor` or
/// `addWasmProcessor` throw.
ZxFrameTask<FzxCameraResult> addFzxProcessor(
  ZxCamera camera, {
  double? maxRate,
}) => platform.addFzxProcessor(camera, maxRate);
