import 'package:zx_camera/zx_camera.dart';

import 'fzx_processor.dart';

/// See `fzx_camera_task.dart`.
ZxFrameTask<FzxCameraResult> addFzxProcessor(
  ZxCamera camera,
  double? maxRate,
) => throw UnsupportedError('No camera processor on this platform.');
