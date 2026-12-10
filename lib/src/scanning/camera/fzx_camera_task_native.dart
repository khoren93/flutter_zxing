import 'dart:ffi';

import 'package:zx_camera/ffi.dart';
import 'package:zx_camera/zx_camera.dart';

import '../../engine/fzx_bindings.dart';
import 'fzx_processor.dart';

/// See `fzx_camera_task.dart`.
ZxFrameTask<FzxCameraResult> addFzxProcessor(ZxCamera camera, double? maxRate) {
  checkFzxCameraAbi(fzxCameraAbiVersion());
  final Pointer<FzxCameraProcessor> processor = fzxCameraCreate();
  if (processor == nullptr) {
    throw StateError('No memory for the camera processor.');
  }
  return camera.addNativeProcessor(
    processor.cast<ZxcProcessor>(),
    decode: (ZxNativeResult result) => decodeFzxCameraResult(result.bytes),
    maxRate: maxRate,
  );
}
