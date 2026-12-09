import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../core/core.dart';
import '../frames/frame.dart';
import '../frames/frame_processor.dart';
import '../frames/frame_task.dart';
import '../frames/image.dart';
import '../frames/native_result.dart';
import '../frames/pixel_format.dart';
import '../frames/wasm_module.dart';
import '../platform/camera_platform.dart';
import 'camera_config.dart';
import 'camera_device.dart';
import 'camera_exception.dart';
import 'camera_permission.dart';
import 'camera_runner.dart';
import 'camera_state.dart';

/// A camera: opens it, controls it and hands out its frames.
///
/// ```dart
/// final camera = ZxCamera();
/// await camera.open();
/// ```
///
/// Show it with a `ZxCameraPreview`, or use its frames without one. There are
/// three ways to them, from the fastest to the simplest:
///
///  * a processor in native code, on a thread of its own: `addNativeProcessor`
///    in `package:zx_camera/ffi.dart`;
///  * a processor in Dart, in an isolate of its own: [process] and
///    [addProcessor];
///  * a stream of copies: [images].
///
/// On the web, where Dart has no other isolate that could read the frames,
/// processors in Dart run in that of the app, and native code is not there.
///
/// The first two read the frames where they are in memory. Several run at once,
/// each at its own speed: a slow one skips frames and slows down neither the
/// camera nor the preview. Frames they hold come out of a few buffers, so many
/// slow ones at a time take frames from each other; see [ZxCameraStats.lost].
/// While none of them wants frames, the camera makes none for them: the preview
/// alone costs less.
///
/// The camera follows the app: it stops in the background and goes on when the
/// app is back. [value] tells what it does.
///
/// One camera runs at a time. Opening a second `ZxCamera` interrupts the first,
/// which goes on when the second closes: a page pushed over another one needs
/// no care.
///
/// The calls that change what the camera does run one after the other, in the
/// order they were made. After [dispose] they throw a [StateError], except
/// [close] and [dispose], which do nothing.
final class ZxCamera implements ValueListenable<ZxCameraState> {
  /// Creates a camera, to [open] with [config].
  ZxCamera([this._initialConfig = const ZxCameraConfig()]);

  final ZxCameraConfig _initialConfig;

  late final CameraRunner _runner = CameraRunner(
    _initialConfig,
    () => _tasks.createSession(),
  );
  CameraCore? _core;
  bool _disposed = false;

  /// The core, made when something needs it: a camera that only shows a preview
  /// has none. That of a camera that was disposed of takes no tasks.
  CameraCore get _tasks {
    var core = _core;
    if (core == null) {
      core = _core = CameraCore()..wantsFrames.addListener(_onFramesWanted);
      if (_disposed) {
        core.dispose();
      }
    }
    return core;
  }

  /// Whether there is a camera implementation for this platform: Android, iOS,
  /// macOS, Windows, Linux and the web, on a secure page of a browser with
  /// cameras.
  /// Elsewhere [devices] is empty, and [open] and the calls about permissions
  /// throw [ZxCameraErrorCode.unsupported].
  static bool get isSupported => CameraPlatform.instance.isSupported;

  /// The cameras of the device, the system's default one first. Needs no
  /// permission.
  static Future<List<ZxCameraDevice>> devices() =>
      CameraPlatform.instance.devices();

  /// The cameras of the device whenever one is connected or disconnected. A
  /// broadcast stream, which does not begin with the cameras there are: see
  /// [devices] for them.
  static Stream<List<ZxCameraDevice>> get deviceChanges =>
      CameraPlatform.instance.deviceChanges;

  /// Whether the app may use the camera, without asking the user.
  static Future<ZxCameraPermission> checkPermission() =>
      CameraPlatform.instance.checkPermission();

  /// Asks the user for the camera if the system still does, and returns the
  /// answer. [open] does it on its own.
  static Future<ZxCameraPermission> requestPermission() =>
      CameraPlatform.instance.requestPermission();

  /// Opens the app's page in the system's settings, where a
  /// [ZxCameraPermission.blocked] camera can be allowed.
  static Future<void> openSettings() => CameraPlatform.instance.openSettings();

  /// The time now on the clock of [ZxFrame.time]: the system's monotonic
  /// clock, shared by all isolates.
  static Duration get now => coreNow();

  /// What the camera is, or will be, opened with. Change it with [configure].
  ZxCameraConfig get config => _runner.config;

  /// What the camera does now.
  @override
  ZxCameraState get value => _runner.state.value;

  @override
  void addListener(VoidCallback listener) =>
      _runner.state.addListener(listener);

  @override
  void removeListener(VoidCallback listener) =>
      _runner.state.removeListener(listener);

  void _onFramesWanted() =>
      _runner.framesWanted = _core?.wantsFrames.value ?? false;

  /// The frames so far.
  ZxCameraStats get stats => _core?.stats ?? const ZxCameraStats();

  /// Opens the camera; asks the user for the permission first if needed.
  ///
  /// Completes when the camera runs, or the system does not let it run yet, or
  /// it was closed meanwhile. Throws a [ZxCameraException] if it cannot be
  /// opened, which is also the [ZxCameraState.error]: where the state is shown,
  /// the error of the future can be ignored, as `camera.open().ignore()` does.
  ///
  /// Resumes a paused camera, takes over from another `ZxCamera`, and does
  /// nothing if it runs already.
  Future<void> open() async => _live.open();

  /// Changes the [config]. An open camera is opened anew if it has to be; a
  /// paused one stays paused.
  ///
  /// Throws a [ZxCameraException] if the camera cannot be opened with it. It
  /// has failed then, with that as the [ZxCameraState.error], and [config] is
  /// the new one.
  Future<void> configure(ZxCameraConfig config) async =>
      _live.configure(config);

  /// Stops the camera for a while: usually quicker to [resume] than to [open].
  /// The preview keeps the last frame until the app goes to the background.
  /// Processors finish the frame in work and get no other. Does nothing if it
  /// is not open.
  Future<void> pause() async => _live.pause();

  /// Goes on after [pause]. Does nothing if it is not paused.
  Future<void> resume() async => _live.resume();

  /// Releases the camera. Can be [open]ed again.
  Future<void> close() => _runner.close();

  /// Closes the camera for good and cancels its tasks.
  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    unawaited(_runner.close());
    _core?.dispose();
  }

  CameraRunner get _live {
    _checkLive();
    return _runner;
  }

  void _checkLive() {
    if (_disposed) {
      throw StateError('The camera was disposed of.');
    }
  }

  /// Zooms, between [ZxCameraDevice.minZoom] and [ZxCameraDevice.maxZoom]:
  /// values outside are cut to them.
  ///
  /// This goes for every control:
  ///
  ///  * It completes when the camera has accepted it. One replaced by a newer
  ///    one before that completes with the newer one.
  ///  * It works from [open] on, also before the camera runs, while it is
  ///    paused and while it is interrupted: it completes at once then, and
  ///    takes effect when the camera goes on. The values last until the camera
  ///    is closed or is another device.
  ///  * It throws a [ZxCameraException]: [ZxCameraErrorCode.notOpen] if the
  ///    camera is closed or has failed, and [ZxCameraErrorCode.unsupported] if
  ///    the device, once it is known, cannot do it at all (for zoom and
  ///    exposure, if the limits are equal). Before, what it cannot do is left
  ///    out.
  Future<void> setZoom(double zoom) async => _live.setZoom(zoom);

  /// Turns the torch on or off.
  Future<void> setTorch(bool on) async => _live.setTorch(on);

  /// Focuses on a [point] of the picture, in fractions of it, and exposes for
  /// it, as far as the device can. `ZxPreviewLayout.toPicture` gives the point
  /// of a tap.
  ///
  /// Lasts until [resetFocus], or until the scene changes or a few seconds have
  /// passed, as the platform does it. With [lock], focus and exposure stay
  /// where they are found, whatever the scene does, until [resetFocus] or the
  /// next [focusAt]: for a long press, or for codes that are always at the
  /// same distance. [ZxCameraState.focusLocked] tells. A lock is given again
  /// after an interruption, and ends with the device, as the other controls
  /// do. With [lock] the device has to have [ZxCameraDevice.canLockFocus].
  Future<void> focusAt(Offset point, {bool lock = false}) async =>
      _live.focusAt(point, lock: lock);

  /// Goes back to focusing and exposing on its own, also from a lock.
  Future<void> resetFocus() async => _live.resetFocus();

  /// Makes the picture brighter or darker, in EV, between
  /// [ZxCameraDevice.minExposureOffset] and
  /// [ZxCameraDevice.maxExposureOffset]: values outside are cut to them.
  Future<void> setExposureOffset(double offset) async =>
      _live.setExposureOffset(offset);

  /// Runs [function] on the frames, in an isolate of its own; on the web in
  /// that of the app, where a slow one slows down the app.
  ///
  /// ```dart
  /// final task = camera.process(meanBrightness);
  /// task.results.listen(print);
  /// ```
  ///
  /// A top-level or static function; a closure works if all it captures can be
  /// sent between isolates. See [ZxFrameProcessor.process] for its result and
  /// errors, and [ZxFrameTask.maxRate] for [maxRate].
  ZxFrameTask<R> process<R extends Object>(
    FutureOr<R?> Function(ZxFrame frame) function, {
    double? maxRate,
  }) => addProcessor(_processorOf(function), maxRate: maxRate);

  /// Static, so that the closure holds nothing but the function: it is sent to
  /// another isolate.
  static ZxFrameProcessor<R> Function() _processorOf<R extends Object>(
    FutureOr<R?> Function(ZxFrame frame) function,
  ) =>
      () => _FunctionProcessor(function);

  /// Runs a processor with a state of its own on the frames, in an isolate of
  /// its own, where [create] is called; on the web in that of the app.
  ///
  /// ```dart
  /// final task = camera.addProcessor(FaceDetector.new, maxRate: 10);
  /// ```
  ZxFrameTask<R> addProcessor<R extends Object>(
    ZxFrameProcessor<R> Function() create, {
    double? maxRate,
  }) {
    _checkLive();
    checkRate(maxRate);
    return _tasks.addProcessor(create, maxRate);
  }

  /// Runs a processor of `zxc_processor.h` built for WebAssembly on the
  /// frames, in a worker of its own: on the web, the native processors of
  /// `package:zx_camera/ffi.dart`, with the same C. Throws a
  /// [ZxCameraException] with [ZxCameraErrorCode.unsupported] elsewhere.
  ///
  /// ```dart
  /// final task = camera.addWasmProcessor(
  ///   const ZxWasmModule.asset('packages/edges/web/edges.wasm'),
  ///   create: 'edges_create',
  ///   decode: (result) => EdgeMap(result.bytes),
  /// );
  /// ```
  ///
  /// [create] is the name of the module's export that makes the processor, as
  /// `edges_create()` does natively. The browser copies each frame once, off
  /// the main thread, straight into the module's memory; a frame that comes
  /// while the processor is busy replaces the one waiting, as natively. Each
  /// result is turned by [decode] into what [ZxFrameTask.results] emits; `null`
  /// emits nothing, an error is emitted as one, and so is a
  /// [ZxNativeException] for what the processor reports with `fail`. A trap,
  /// such as an access out of bounds, ends the task with a
  /// [ZxCameraException] with [ZxCameraErrorCode.failed]. Messages of
  /// [ZxFrameTask.send] are `Uint8List`s, as natively.
  ///
  /// The module exports its memory, `malloc`, `free`, its table of functions
  /// (`__indirect_function_table`), growable by two, and [create]. Built with
  /// Emscripten:
  ///
  /// ```sh
  /// emcc -O3 -msimd128 edges.c --no-entry -sSTANDALONE_WASM \
  ///   -sALLOW_MEMORY_GROWTH -sALLOW_TABLE_GROWTH \
  ///   -sEXPORTED_FUNCTIONS=_edges_create,_malloc,_free -o edges.wasm
  /// ```
  ///
  /// It runs in one thread: no threads of its own. Of WASI it has the clocks,
  /// random numbers and `fd_write`, which writes to the console; another
  /// import fails the task when it is called.
  ///
  /// Throws an [ArgumentError] if [maxRate] is not a rate, and a [StateError]
  /// if the camera was disposed of. What goes wrong while the module is
  /// fetched, compiled or started ends the task with a [ZxCameraException].
  ZxFrameTask<R> addWasmProcessor<R extends Object>(
    ZxWasmModule module, {
    required String create,
    required R? Function(ZxNativeResult result) decode,
    double? maxRate,
  }) {
    _checkLive();
    checkRate(maxRate);
    return _tasks.addWasmProcessor(module, create, decode, maxRate);
  }

  /// Copies of the frames, converted in native code as [ZxFrame.convert] does,
  /// for this isolate.
  ///
  /// Simple, but a full HD color image is 8 MB: ask for what you need. Frames
  /// are skipped while the isolate is busy.
  ///
  /// A single-subscription stream: nothing is done before it is listened to.
  /// While it is paused no image is made, and the first one after is of the
  /// newest frame: so `await for` with a body that waits gets each image when
  /// it is ready for it. Paused for more than a second, it asks the camera for
  /// no frames either. An image that cannot be made comes as an error of the
  /// stream, which goes on; it is closed when the camera is disposed of.
  ///
  /// [crop] is in fractions of the picture, for example
  /// `ZxPreviewLayout.visible`.
  Stream<ZxImage> images({
    ZxPixelFormat format = ZxPixelFormat.rgba,
    Rect? crop,
    int? width,
    int? height,
    bool upright = false,
    double? maxRate,
  }) {
    _checkLive();
    checkRate(maxRate);
    return _tasks.images(
      ImageRequest(
        format: format,
        crop: crop ?? ImageRequest.wholePicture,
        width: width,
        height: height,
        upright: upright,
      ),
      maxRate,
    );
  }
}

/// What the preview of [camera] shows.
ValueListenable<CameraView?> cameraView(ZxCamera camera) => camera._runner.view;

/// The core of [camera], for processors in native code.
CameraCore cameraCore(ZxCamera camera) => camera._tasks;

final class _FunctionProcessor<R extends Object> extends ZxFrameProcessor<R> {
  _FunctionProcessor(this._function);

  final FutureOr<R?> Function(ZxFrame frame) _function;

  @override
  FutureOr<R?> process(ZxFrame frame) => _function(frame);
}
