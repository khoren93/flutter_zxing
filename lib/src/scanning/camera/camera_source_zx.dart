// The camera of the scanner on zx_camera: the engine reads the frames where
// they are in memory, in native code on its own thread (WebAssembly on the
// web), and only what it finds comes to Dart. See native/fzx_camera.h.
//
// The camera plugin's source (camera_source_native.dart, and getUserMedia on
// the web) stays beside it until the two are compared; ScannerControllerDebug
// picks one.
import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:zx_camera/zx_camera.dart';

import '../../barcode/barcode.dart';
import '../../engine/engine.dart';
import '../../engine/engine_protocol.dart';
import '../../errors.dart';
import '../../reading/pixel_buffer.dart';
import '../frame_geometry.dart';
import '../scanner_controller.dart';
import '../snapshot.dart';
import 'camera_source.dart';
import 'frame_colors.dart';
import 'fzx_camera_task.dart';
import 'fzx_processor.dart';

/// Results waiting for the controller, at most: they come only with codes,
/// so a few are a long way behind.
const int _maxWaiting = 8;

/// A processor whose camera delivers frames that it does not take for this
/// long is stuck in the engine: it is replaced by a new one.
const Duration _processorStall = Duration(seconds: 5);

/// The camera of the scanner on zx_camera.
final class ZxCameraSource extends CameraSource {
  ZxCamera? _camera;
  ZxFrameTask<FzxCameraResult>? _task;
  StreamSubscription<FzxCameraResult>? _results;
  final ValueNotifier<FrameTransform?> _preview =
      ValueNotifier<FrameTransform?>(null);
  final Queue<_ProcessedFrame> _waiting = Queue<_ProcessedFrame>();
  Completer<CameraFrame?>? _waiter;
  Completer<FzxCameraResult?>? _colorsWaiter;
  ScannerException? _failure;
  bool _wanted = true;
  Uint8List? _settings;
  final CameraTurns _turns = CameraTurns();

  // The watchdog: the camera's frames and the processor's, when last seen
  // to move.
  Timer? _watch;
  int _delivered = 0;
  int _taken = 0;
  Duration _stuckSince = Duration.zero;
  int _skipped = 0;

  /// How often the processor got stuck and was replaced.
  int restarts = 0;

  @override
  bool get readsItself => true;

  @override
  Future<List<ScannerCamera>> cameras() async {
    if (!ZxCamera.isSupported) {
      return const <ScannerCamera>[];
    }
    try {
      return <ScannerCamera>[
        for (final ZxCameraDevice d in await ZxCamera.devices()) _named(d),
      ];
    } on Object {
      return const <ScannerCamera>[];
    }
  }

  /// Phones name their cameras by their side only.
  static bool get _phone =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static ScannerCamera _named(ZxCameraDevice device) => ScannerCamera(
    device.id,
    name: _phone ? null : device.name,
    facing: switch (device.facing) {
      ZxCameraFacing.back => CameraFacing.back,
      ZxCameraFacing.front => CameraFacing.front,
      ZxCameraFacing.external => null,
    },
  );

  @override
  Future<CameraCapabilities> open(
    CameraFacing facing,
    CameraResolution resolution, {
    CameraLens lens = CameraLens.main,
    String? cameraId,
  }) => _turns.run(() => _open(facing, resolution, cameraId));

  Future<CameraCapabilities> _open(
    CameraFacing facing,
    CameraResolution resolution,
    String? cameraId,
  ) async {
    await _close();
    if (!ZxCamera.isSupported) {
      throw const CameraUnsupportedException(
        'This platform or browser has no camera for zx_camera.',
      );
    }
    List<ZxCameraDevice> devices = const <ZxCameraDevice>[];
    try {
      devices = await ZxCamera.devices();
    } on Object {
      // Listed again once the camera is allowed (the web).
    }
    final bool chosen =
        cameraId != null && devices.any((ZxCameraDevice d) => d.id == cameraId);
    final ZxCamera camera = ZxCamera(
      ZxCameraConfig(
        selector: chosen
            ? ZxCameraSelector.device(cameraId)
            : ZxCameraSelector.facing(
                facing == CameraFacing.front
                    ? ZxCameraFacing.front
                    : ZxCameraFacing.back,
              ),
        resolution: switch (resolution) {
          CameraResolution.sd => ZxCameraResolution.vga,
          CameraResolution.hd => ZxCameraResolution.hd,
          CameraResolution.fullHd => ZxCameraResolution.fullHd,
        },
        // zx_camera's default rate is a steady 30 a second: on "any" Android
        // gives 25.
        // A front camera asked for shows a mirror image also where the
        // browser does not tell which way the camera it gave looks.
        mirror: !chosen && facing == CameraFacing.front
            ? ZxMirror.always
            : ZxMirror.front,
      ),
    );
    _camera = camera;
    _locked = false;
    _interruption = null;
    _failure = null;
    camera.addListener(_onCamera);
    _startTask(camera);
    try {
      await camera.open();
    } on ZxCameraException catch (e) {
      await _close();
      throw _error(e);
    }
    final ZxCameraDevice? device = camera.value.device;
    if (devices.isEmpty) {
      try {
        devices = await ZxCamera.devices();
      } on Object {
        // Not listed: no other side to switch to.
      }
    }
    _onCamera();
    _watch = Timer.periodic(const Duration(seconds: 1), (_) => _check());
    final ZxCameraFacing? side = device?.facing;
    return CameraCapabilities(
      hasTorch: device?.hasTorch ?? false,
      minZoom: device?.minZoom ?? 1,
      maxZoom: device?.maxZoom ?? 1,
      hasOtherFacing: devices.any(
        (ZxCameraDevice d) =>
            d.id != device?.id &&
            d.facing != ZxCameraFacing.external &&
            d.facing != side,
      ),
      camera: device == null ? null : _named(device),
      previewMirrored:
          camera.value.geometry?.mirrored ?? side == ZxCameraFacing.front,
      lensZooms: device?.lensZooms ?? const <double>[],
      canLockFocus: device?.canLockFocus ?? false,
      minExposureOffset: device?.minExposureOffset ?? 0,
      maxExposureOffset: device?.maxExposureOffset ?? 0,
    );
  }

  /// The processor for [camera], with the settings the controller gave.
  void _startTask(ZxCamera camera) {
    final ZxFrameTask<FzxCameraResult> task = addFzxProcessor(camera);
    _task = task;
    task.enabled = _wanted;
    final Uint8List? settings = _settings;
    if (settings != null) {
      task.send(settings);
    }
    _skipped = 0;
    _results = task.results.listen(
      (FzxCameraResult result) => _onResult(task, result),
      onError: (Object error) {
        if (identical(task, _task)) {
          debugPrint('flutter_zxing: the camera processor failed: $error');
        }
      },
    );
  }

  void _onResult(ZxFrameTask<FzxCameraResult> task, FzxCameraResult result) {
    if (!identical(task, _task)) {
      return;
    }
    final Completer<FzxCameraResult?>? colors = _colorsWaiter;
    if (colors != null && result.colors != null) {
      _colorsWaiter = null;
      colors.complete(result);
    }
    final int skipped = task.stats.skipped;
    // Arrived when it was captured: the latency of a sample is that of the
    // camera, the processor and the way to Dart.
    final int age = ZxCamera.now.inMicroseconds - result.timeNs ~/ 1000;
    final _ProcessedFrame frame = _ProcessedFrame(
      result,
      cameraClock.elapsedMicroseconds - (age > 0 ? age : 0),
      skipped - _skipped,
    );
    _skipped = skipped;
    final Completer<CameraFrame?>? waiter = _waiter;
    if (waiter != null) {
      _waiter = null;
      waiter.complete(frame);
      return;
    }
    _waiting.addLast(frame);
    while (_waiting.length > _maxWaiting) {
      _waiting.removeFirst();
    }
  }

  void _onCamera() {
    final ZxCamera? camera = _camera;
    if (camera == null) {
      return;
    }
    final ZxCameraState state = camera.value;
    final ZxFrameGeometry? g = state.geometry;
    if (g != null) {
      final FrameTransform transform = FrameTransform(
        Size(g.width.toDouble(), g.height.toDouble()),
        rotation: g.rotation,
        mirrored: g.mirrored,
      );
      if (_preview.value != transform) {
        _preview.value = transform;
      }
    }
    if (state.focusLocked != _locked) {
      _locked = state.focusLocked;
      _changes.notify();
    }
    // Another app took the camera: zx_camera gets it back by itself.
    final bool inUse =
        state.status == ZxCameraStatus.interrupted &&
        state.interruption == ZxCameraInterruption.inUse;
    if (inUse != (_interruption != null)) {
      _interruption = inUse ? const CameraInUseException() : null;
      _changes.notify();
    }
    final ZxCameraException? error = state.error;
    if (state.status == ZxCameraStatus.failed && error != null) {
      _failure = _error(error);
      final Completer<CameraFrame?>? waiter = _waiter;
      _waiter = null;
      waiter?.completeError(_failure!);
    }
  }

  /// Replaces a processor that takes no frame while the camera delivers
  /// them: one stuck in the engine, whose thread cannot be stopped.
  void _check() {
    final ZxCamera? camera = _camera;
    final ZxFrameTask<FzxCameraResult>? task = _task;
    if (camera == null || task == null) {
      return;
    }
    final int delivered = camera.stats.delivered;
    final int taken = task.stats.processed + task.stats.failed;
    final Duration now = ZxCamera.now;
    if (!task.enabled ||
        !camera.value.isRunning ||
        taken != _taken ||
        delivered == _delivered) {
      _taken = taken;
      _delivered = delivered;
      _stuckSince = now;
      return;
    }
    _delivered = delivered;
    if (now - _stuckSince < _processorStall) {
      return;
    }
    debugPrint(
      'flutter_zxing: the camera processor took no frame for '
      '${_processorStall.inSeconds} s; starting a new one',
    );
    restarts++;
    _stuckSince = now;
    unawaited(_results?.cancel());
    unawaited(task.cancel());
    _startTask(camera);
  }

  static ScannerException _error(ZxCameraException e) {
    final String text = e.message == null
        ? e.code.name
        : '${e.code.name}: ${e.message}';
    return switch (e.code) {
      ZxCameraErrorCode.permissionDenied => CameraPermissionException(text),
      ZxCameraErrorCode.notFound => CameraNotFoundException(text),
      ZxCameraErrorCode.unsupported => CameraUnsupportedException(text),
      _ => CameraFailureException(text),
    };
  }

  @override
  Future<void> close() => _turns.run(_close);

  Future<void> _close() async {
    _watch?.cancel();
    _watch = null;
    final ZxCamera? camera = _camera;
    _camera = null;
    final ZxFrameTask<FzxCameraResult>? task = _task;
    _task = null;
    unawaited(_results?.cancel());
    _results = null;
    _waiting.clear();
    final Completer<CameraFrame?>? waiter = _waiter;
    _waiter = null;
    waiter?.complete(null);
    final Completer<FzxCameraResult?>? colors = _colorsWaiter;
    _colorsWaiter = null;
    colors?.complete(null);
    _preview.value = null;
    if (camera != null) {
      camera.removeListener(_onCamera);
      await task?.cancel();
      await camera.close();
      camera.dispose();
    }
  }

  @override
  void dispose() {
    unawaited(close());
    _preview.dispose();
    _changes.dispose();
  }

  @override
  void setFramesWanted(bool wanted) {
    if (wanted && !_wanted) {
      // What the camera found before the pause is not handed out after it.
      _waiting.clear();
    }
    _wanted = wanted;
    _task?.enabled = wanted || _colorsWaiter != null;
  }

  @override
  Future<CameraFrame?> nextFrame() {
    final ScannerException? failure = _failure;
    if (failure != null) {
      return Future<CameraFrame?>.error(failure);
    }
    if (_camera == null) {
      return Future<CameraFrame?>.value();
    }
    if (_waiting.isNotEmpty) {
      return Future<CameraFrame?>.value(_waiting.removeFirst());
    }
    return (_waiter ??= Completer<CameraFrame?>()).future;
  }

  @override
  void configure(
    EngineReadOptions options,
    Rect window, {
    required bool once,
    required bool samples,
    bool pixels = false,
  }) {
    final Uint8List settings = fzxCameraSettings(
      options,
      window: window,
      once: once,
      samples: samples,
      pixels: pixels,
    );
    final Uint8List? before = _settings;
    if (before != null && listEquals(before, settings)) {
      return;
    }
    _settings = settings;
    _task?.send(settings);
  }

  @override
  void goOn() => _task?.send(fzxCameraGoOn());

  @override
  Future<(FrameColors, FrameTransform)?> nextColors() async {
    final ZxFrameTask<FzxCameraResult>? task = _task;
    if (task == null) {
      return null;
    }
    final Completer<FzxCameraResult?> waiter = _colorsWaiter ??=
        Completer<FzxCameraResult?>();
    task
      ..enabled = true
      ..send(fzxCameraColors());
    final FzxCameraResult? result = await waiter.future.timeout(
      const Duration(seconds: 2),
      onTimeout: () {
        if (identical(_colorsWaiter, waiter)) {
          _colorsWaiter = null;
        }
        return null;
      },
    );
    if (identical(task, _task)) {
      task.enabled = _wanted;
    }
    final FrameColors? colors = result?.colors;
    if (result == null || colors == null) {
      return null;
    }
    return (colors, _transformOf(result));
  }

  @override
  ValueListenable<FrameTransform?> get previewTransform => _preview;

  @override
  Orientation uiShape = Orientation.portrait;

  @override
  Widget buildPreview() {
    final ZxCamera? camera = _camera;
    // Laid out at the size of the picture by the scanner, which fits it.
    return camera == null
        ? const SizedBox.expand()
        : ZxCameraPreview(camera, fit: BoxFit.fill);
  }

  @override
  Future<void> setTorch(bool on) async {
    try {
      await _camera?.setTorch(on);
    } on ZxCameraException catch (e) {
      throw _error(e);
    }
  }

  @override
  Future<void> setZoom(double zoom) async {
    try {
      await _camera?.setZoom(zoom);
    } on ZxCameraException {
      // Closed meanwhile, or no zoom: the state says what there is.
    }
  }

  @override
  Future<void> setFocusPoint(Offset point, {bool lock = false}) async {
    final ZxCamera? camera = _camera;
    if (camera == null || !(camera.value.device?.canFocus ?? false)) {
      return;
    }
    try {
      await camera.focusAt(
        point,
        lock: lock && (camera.value.device?.canLockFocus ?? false),
      );
    } on ZxCameraException {
      // Closed meanwhile.
    }
  }

  @override
  Future<void> resetFocus() async {
    try {
      await _camera?.resetFocus();
    } on ZxCameraException {
      // Closed meanwhile.
    }
  }

  @override
  Future<void> setExposureOffset(double offset) async {
    try {
      await _camera?.setExposureOffset(offset);
    } on ZxCameraException {
      // Closed meanwhile.
    }
  }

  @override
  bool get focusLocked => _camera?.value.focusLocked ?? false;

  @override
  ScannerException? get interruption => _camera == null ? null : _interruption;
  ScannerException? _interruption;

  /// Whether the camera held focus when it last told.
  bool _locked = false;
  final _Changes _changes = _Changes();

  @override
  Listenable get changes => _changes;

  @override
  LensFocus? lensFocus() => null;
}

FrameTransform _transformOf(FzxCameraResult result) => FrameTransform(
  Size(result.width.toDouble(), result.height.toDouble()),
  rotation: result.rotation,
  mirrored: result.mirrored,
);

/// A frame the processor read: its result, without its pixels.
final class _ProcessedFrame extends CameraFrame {
  _ProcessedFrame(this.result, this.arrivalMicros, this.dropped);

  final FzxCameraResult result;

  @override
  final int arrivalMicros;

  @override
  final int dropped;

  @override
  FrameTransform get transform => _transformOf(result);

  @override
  PixelBuffer? get pixels => null;

  // zx_camera's frames are never mirrored: the preview mirrors them.
  @override
  bool get mirrored => false;

  @override
  FrameColors? get colors => result.colors;

  @override
  Rect? get readCrop => result.window;

  @override
  PixelBuffer? get readPixels => switch (result.pixels) {
    final FrameCut p => PixelBuffer(p.gray, width: p.width, height: p.height),
    null => null,
  };

  @override
  FrameCut? cut(List<BarcodePosition> positions, {List<bool>? linear}) =>
      result.cut;

  @override
  Future<EngineReadResult> read(
    BarcodeEngine engine,
    Rect? crop,
    EngineReadOptions options,
  ) async =>
      (result.barcodes ??
              EngineReadResult(
                barcodes: const <Barcode>[],
                imageWidth: result.width,
                imageHeight: result.height,
                engineMicros: result.readMicros ?? 0,
              ))
          .asPrinted(options);
}

/// Tells the controller of changes of the camera's controls: one notifier
/// for every camera the source opens.
final class _Changes extends ChangeNotifier {
  void notify() => notifyListeners();
}
