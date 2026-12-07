// The brightness on the web: native/mean_brightness.c, the same C as on the
// phones, built for WebAssembly (tool/build_wasm.sh) and run in a worker.
import 'dart:typed_data';

import 'package:zx_camera/zx_camera.dart';

/// How it runs, in words.
const brightnessDetail = 'C in WebAssembly, in a worker · one copy';

/// Mean brightness of the frames of [camera].
ZxFrameTask<double> addBrightness(ZxCamera camera) => camera.addWasmProcessor(
  const ZxWasmModule.asset('assets/wasm/mean_brightness.wasm'),
  create: 'mean_brightness_create',
  decode: (result) =>
      ByteData.sublistView(result.bytes).getFloat64(0, Endian.little),
);
