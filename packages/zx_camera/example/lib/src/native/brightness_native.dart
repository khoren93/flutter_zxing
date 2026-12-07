// The brightness in C: native/mean_brightness.c.
import 'package:zx_camera/zx_camera.dart';

import '../../native_brightness.dart';

/// How it runs, in words.
const brightnessDetail = 'Native, in C · no copy';

/// Mean brightness of the frames of [camera].
ZxFrameTask<double> addBrightness(ZxCamera camera) =>
    addNativeBrightness(camera);
