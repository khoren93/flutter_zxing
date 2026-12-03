import 'dart:ffi';
import 'dart:typed_data';

import 'package:zx_camera/ffi.dart';
import 'package:zx_camera/zx_camera.dart';

@Native<Pointer<ZxcProcessor> Function()>(symbol: 'mean_brightness_create')
external Pointer<ZxcProcessor> _create();

/// Runs native/mean_brightness.c on the frames of a camera: no copies, and no
/// Dart code but for the results.
ZxFrameTask<double> addNativeBrightness(ZxCamera camera, {double? maxRate}) =>
    camera.addNativeProcessor(
      _create(),
      decode: (result) =>
          ByteData.sublistView(result.bytes).getFloat64(0, Endian.host),
      maxRate: maxRate,
    );

/// Makes it look at every [step]th pixel and row only.
void setStep(ZxFrameTask<double> task, int step) =>
    task.send(Uint8List(4)..buffer.asInt32List()[0] = step);
