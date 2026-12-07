import 'package:flutter/foundation.dart';

import '../camera/camera_exception.dart';
import '../camera/camera_state.dart';
import '../frames/frame.dart';
import '../frames/frame_geometry.dart';
import '../frames/frame_processor.dart';
import '../frames/frame_task.dart';
import '../frames/image.dart';
import '../frames/native_result.dart';
import '../frames/pixel_format.dart';
import '../frames/wasm_module.dart';
import 'core.dart';

const _unsupported = ZxCameraException(
  ZxCameraErrorCode.unsupported,
  'no native code on this platform',
);

/// Where there is no native code: a camera without frames.
final class CameraCoreImpl implements CameraCore {
  @override
  ZxCameraStats get stats => const ZxCameraStats();

  @override
  final ValueListenable<bool> wantsFrames = ValueNotifier(false);

  @override
  int createSession() => 0;

  @override
  ZxFrameTask<R> addProcessor<R extends Object>(
    ZxFrameProcessor<R> Function() create,
    double? maxRate,
  ) => throw _unsupported;

  @override
  Stream<ZxImage> images(ImageRequest request, double? maxRate) =>
      throw _unsupported;

  @override
  ZxFrameTask<R> addWasmProcessor<R extends Object>(
    ZxWasmModule module,
    String create,
    R? Function(ZxNativeResult result) decode,
    double? maxRate,
  ) => throw _unsupported;

  @override
  void dispose() {}
}

final _clock = Stopwatch()..start();

/// See `core.dart`.
Duration coreNow() => _clock.elapsed;

/// See `core.dart`.
int platformFunctions() => 0;

/// See `core.dart`.
void endSession(int session) {}

/// See `core.dart`.
void submitCopy(int session, ZxFrame frame) {}

/// See `core.dart`.
void startSession(int session) {}

/// See `core.dart`.
void stopSession(int session) {}

/// See `core.dart`.
ZxFrame createFrame({
  required ZxPixelFormat format,
  required ZxFrameGeometry geometry,
  required List<ZxPlane> planes,
  required ZxColorMatrix colorMatrix,
  required bool fullRange,
  required Duration time,
  required int sequence,
}) => throw UnsupportedError('no native code on this platform');
