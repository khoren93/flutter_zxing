// A camera for tests: frames are pushed by the test, decoding returns the
// barcodes the test put in the frame.
import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_zxing/flutter_zxing.dart';
import 'package:flutter_zxing/src/engine/engine.dart';
import 'package:flutter_zxing/src/engine/engine_protocol.dart';
import 'package:flutter_zxing/src/scanning/camera/camera_source.dart';
import 'package:flutter_zxing/src/scanning/frame_geometry.dart';

/// A QR code with [text] whose corners span [rect] of the delivered frame.
Barcode fakeBarcode(String text, Rect rect) => Barcode(
  format: BarcodeFormat.qrCode,
  text: text,
  bytes: Uint8List(0),
  position: BarcodePosition(
    topLeft: rect.topLeft,
    topRight: rect.topRight,
    bottomRight: rect.bottomRight,
    bottomLeft: rect.bottomLeft,
  ),
);

/// A frame holding [barcodes] (positions in the delivered frame).
final class FakeFrame extends CameraFrame {
  FakeFrame(
    this.transform, [
    this.barcodes = const <Barcode>[],
    this.error,
    this.hang = false,
    this.pixels,
  ]);

  @override
  final FrameTransform transform;
  final List<Barcode> barcodes;

  /// Thrown by [read] instead of decoding.
  final Exception? error;

  /// Whether [read] never completes, like a stuck engine.
  final bool hang;

  /// The crop the controller asked for.
  Rect? crop;

  /// The options the controller decoded with.
  EngineReadOptions? options;

  @override
  final int arrivalMicros = cameraClock.elapsedMicroseconds;

  @override
  int dropped = 0;

  /// The frame's pixels, for cut-outs; none by default.
  @override
  final PixelBuffer? pixels;

  @override
  bool get mirrored => false;
  bool wasRead = false;

  /// While set, [read] waits for it.
  Completer<void>? gate;

  @override
  Future<EngineReadResult> read(
    BarcodeEngine engine,
    Rect? crop,
    EngineReadOptions options,
  ) async {
    this.crop = crop;
    this.options = options;
    wasRead = true;
    if (gate != null) {
      await gate!.future;
    }
    if (hang) {
      return Completer<EngineReadResult>().future;
    }
    if (error != null) {
      throw error!;
    }
    return EngineReadResult(
      barcodes: barcodes,
      imageWidth: transform.frameSize.width.round(),
      imageHeight: transform.frameSize.height.round(),
    );
  }
}

/// A camera whose frames come from [push].
final class FakeCamera extends CameraSource {
  FakeCamera({
    this.transform = const FrameTransform(Size(640, 480), rotation: 90),
    this.capabilities = const CameraCapabilities(
      hasTorch: true,
      maxZoom: 4,
      hasOtherFacing: true,
    ),
    this.preview,
  });

  /// What the preview shows; a blue box by default.
  final Widget? preview;

  /// How frames and the preview are shown.
  FrameTransform transform;
  CameraCapabilities capabilities;

  /// While set, [open] waits for it.
  Completer<void>? openGate;

  /// Thrown by the next [open].
  ScannerException? openError;

  /// Thrown by [setTorch].
  Exception? torchError;

  /// Thrown by the next [nextFrame], like a camera another app took.
  ScannerException? frameError;

  /// Sides without a camera: [open] throws [CameraNotFoundException].
  Set<CameraFacing> missing = <CameraFacing>{};

  final List<CameraFacing> opened = <CameraFacing>[];

  /// Whether the preview is known only from the first frame, as on iOS.
  bool previewOnFirstFrame = false;

  /// For each [open]: the lens asked for.
  final List<CameraLens> lenses = <CameraLens>[];
  int closed = 0;
  bool? torch;
  double? zoom;
  Offset? focus;
  bool get isOpen => _open;

  bool _open = false;
  final Queue<FakeFrame> _frames = Queue<FakeFrame>();
  Completer<void>? _waiter;
  final ValueNotifier<FrameTransform?> _preview =
      ValueNotifier<FrameTransform?>(null);
  Orientation _shape = Orientation.portrait;

  /// Fails the open camera with [error], as when another app takes it.
  void fail(ScannerException error) {
    frameError = error;
    final Completer<void>? waiter = _waiter;
    _waiter = null;
    waiter?.complete();
  }

  /// Delivers a frame with [barcodes] and returns it.
  FakeFrame push([
    List<Barcode> barcodes = const <Barcode>[],
    Exception? error,
    bool hang = false,
    PixelBuffer? pixels,
  ]) {
    if (_open && _preview.value == null) {
      _preview.value = transform;
    }
    final FakeFrame frame = FakeFrame(transform, barcodes, error, hang, pixels);
    _frames.add(frame);
    final Completer<void>? waiter = _waiter;
    _waiter = null;
    waiter?.complete();
    return frame;
  }

  /// The cameras [cameras] lists; none by default.
  List<ScannerCamera> devices = const <ScannerCamera>[];

  /// For each [open]: the camera id asked for.
  final List<String?> cameraIds = <String?>[];

  @override
  Future<List<ScannerCamera>> cameras() async => devices;

  @override
  Future<CameraCapabilities> open(
    CameraFacing facing,
    CameraResolution resolution, {
    CameraLens lens = CameraLens.main,
    String? cameraId,
  }) {
    opened.add(facing);
    lenses.add(lens);
    cameraIds.add(cameraId);
    // Like the real cameras: opens and closes one after the other, in the
    // order asked for.
    return _turns.run(() async {
      if (openGate != null) {
        await openGate!.future;
      }
      final ScannerException? error = openError;
      if (error != null) {
        openError = null;
        throw error;
      }
      if (missing.contains(facing)) {
        throw CameraNotFoundException('No ${facing.name} camera');
      }
      if (_open) {
        // A camera still open is closed first.
        _closeNow();
      }
      _open = true;
      if (!previewOnFirstFrame) {
        _preview.value = transform;
      }
      // The camera with the id, else the first of the side.
      final ScannerCamera? camera =
          devices.where((ScannerCamera c) => c.id == cameraId).firstOrNull ??
          devices.where((ScannerCamera c) => c.facing == facing).firstOrNull;
      final CameraCapabilities c = capabilities;
      return CameraCapabilities(
        hasTorch: c.hasTorch,
        minZoom: c.minZoom,
        maxZoom: c.maxZoom,
        ultraWide: c.ultraWide,
        telephoto: c.telephoto,
        hasOtherFacing: c.hasOtherFacing,
        camera: camera ?? c.camera,
        previewMirrored: c.previewMirrored,
        lensZooms: c.lensZooms,
        canLockFocus: c.canLockFocus,
        minExposureOffset: c.minExposureOffset,
        maxExposureOffset: c.maxExposureOffset,
      );
    });
  }

  final CameraTurns _turns = CameraTurns();

  @override
  Future<void> close() {
    _locked.value = false;
    final Completer<void>? waiter = _waiter;
    _waiter = null;
    waiter?.complete();
    return _turns.run(() async {
      if (closeGate != null) {
        await closeGate!.future;
      }
      _closeNow();
    });
  }

  /// While set, [close] waits for it.
  Completer<void>? closeGate;

  void _closeNow() {
    closed++;
    _open = false;
    torch = null;
    _frames.clear();
    _preview.value = null;
    final Completer<void>? waiter = _waiter;
    _waiter = null;
    waiter?.complete();
  }

  /// Whether the controller let go of the source.
  bool disposed = false;

  @override
  void dispose() => disposed = true;

  /// What the controller last asked of [setFramesWanted].
  bool framesWanted = true;

  @override
  void setFramesWanted(bool wanted) => framesWanted = wanted;

  @override
  Future<CameraFrame?> nextFrame() async {
    while (_open) {
      final ScannerException? error = frameError;
      if (error != null) {
        frameError = null;
        throw error;
      }
      if (_frames.isNotEmpty) {
        return _frames.removeFirst();
      }
      await (_waiter ??= Completer<void>()).future;
    }
    return null;
  }

  @override
  ValueListenable<FrameTransform?> get previewTransform => _preview;

  @override
  Orientation get uiShape => _shape;

  @override
  set uiShape(Orientation value) => _shape = value;

  /// How many times the preview was built.
  int previewBuilds = 0;

  /// Changes how frames and the preview are shown, as the camera does when
  /// the device turns.
  void turn(FrameTransform value) {
    transform = value;
    if (_open) {
      _preview.value = value;
    }
  }

  @override
  Widget buildPreview() =>
      (previewBuilds++, preview).$2 ??
      const ColoredBox(
        key: ValueKey<String>('fake preview'),
        color: Color(0xFF336699),
      );

  @override
  Future<void> setTorch(bool on) async {
    if (torchGate != null) {
      await torchGate!.future;
    }
    if (torchError != null) {
      throw torchError!;
    }
    // Like the real cameras: a closed camera has no torch to switch.
    if (_open) {
      torch = on;
    }
  }

  /// While set, [setTorch] waits for it.
  Completer<void>? torchGate;

  @override
  Future<void> setZoom(double zoom) async => this.zoom = zoom;

  @override
  Future<void> setFocusPoint(Offset point, {bool lock = false}) async {
    focus = point;
    _locked.value = lock && capabilities.canLockFocus;
  }

  @override
  Future<void> resetFocus() async => _locked.value = false;

  /// The last exposure offset asked for.
  double? exposure;

  @override
  Future<void> setExposureOffset(double offset) async => exposure = offset;

  /// Focus held by [setFocusPoint] with `lock`, where
  /// [CameraCapabilities.canLockFocus].
  final ValueNotifier<bool> _locked = ValueNotifier<bool>(false);

  @override
  bool get focusLocked => _locked.value;

  /// Another app holding the camera ([interrupt]).
  final ValueNotifier<ScannerException?> _interruption =
      ValueNotifier<ScannerException?>(null);

  @override
  ScannerException? get interruption => _interruption.value;

  /// Another app takes the camera or gives it back (`null`).
  set interruption(ScannerException? e) => _interruption.value = e;

  @override
  Listenable get changes =>
      Listenable.merge(<Listenable>[_locked, _interruption]);

  /// The lens position [lensFocus] reports; `null` like a camera that does
  /// not say.
  double? lens;

  @override
  LensFocus? lensFocus() {
    final double? position = lens;
    return position == null ? null : LensFocus(position);
  }
}
