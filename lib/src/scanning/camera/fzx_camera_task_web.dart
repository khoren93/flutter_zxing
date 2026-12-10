import 'package:zx_camera/zx_camera.dart';

import 'fzx_processor.dart';

/// native/fzx_camera.cpp built for WebAssembly by tool/build_wasm.sh, in the
/// package's web assets. zx_camera's worker refuses a processor of another
/// ABI version.
const ZxWasmModule fzxCameraModule = ZxWasmModule.asset(
  'packages/flutter_zxing/assets/web/fzx_camera.wasm',
);

/// See `fzx_camera_task.dart`.
ZxFrameTask<FzxCameraResult> addFzxProcessor(
  ZxCamera camera,
  double? maxRate,
) => camera.addWasmProcessor(
  fzxCameraModule,
  create: 'fzx_camera_create',
  decode: (ZxNativeResult result) => decodeFzxCameraResult(result.bytes),
  maxRate: maxRate,
);
