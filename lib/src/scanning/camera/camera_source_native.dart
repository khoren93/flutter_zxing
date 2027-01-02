// The camera on Android, iOS and the desktop, through the camera plugin
// (camera_desktop on macOS, Linux and Windows).
//
// Only the scanned plane is read: the luminance (Y) plane of YUV frames, the
// BGRA plane on the desktop. The engine copies just the scan window of it,
// once, into native memory (NativeBackend.readPixels).
import 'dart:async';

import 'package:camera/camera.dart';
import 'package:camera_platform_interface/camera_platform_interface.dart'
    show CameraErrorEvent, CameraPlatform;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart'
    show DeviceOrientation, MissingPluginException;
import 'package:flutter/widgets.dart';

import '../../engine/engine.dart';
import '../../engine/engine_protocol.dart';
import '../../errors.dart';
import '../../reading/pixel_buffer.dart';
import '../frame_geometry.dart';
import '../scanner_controller.dart';
import 'camera_source.dart';
import 'frame_colors.dart';
import 'ios_lens.dart';

/// The camera of this platform.
CameraSource createCameraSource() => NativeCameraSource();

/// A camera through the camera plugin.
final class NativeCameraSource extends CameraSource {
  CameraController? _camera;
  CameraDescription? _description;

  /// The open iPhone camera itself, for its focus (the plugin does not
  /// report it).
  IosLens? _lens;
  CameraImage? _latest;
  int _latestAt = 0;
  int _received = 0;
  int _taken = 0;
  Completer<void>? _waiter;

  /// Whether frames are wanted ([setFramesWanted]), and whether the stream
  /// is being turned to match.
  bool _framesWanted = true;
  bool _turningFrames = false;
  Orientation _uiShape = Orientation.portrait;
  DeviceOrientation _ui = DeviceOrientation.portraitUp;
  final ValueNotifier<FrameTransform?> _preview =
      ValueNotifier<FrameTransform?>(null);

  static bool get _android => defaultTargetPlatform == TargetPlatform.android;
  static bool get _ios => defaultTargetPlatform == TargetPlatform.iOS;
  static bool get _windows => defaultTargetPlatform == TargetPlatform.windows;

  @override
  ValueListenable<FrameTransform?> get previewTransform => _preview;

  @override
  Orientation get uiShape => _uiShape;

  @override
  set uiShape(Orientation value) {
    _uiShape = value;
    _updateOrientation();
  }

  /// Works out the UI orientation again from the UI's shape and the device
  /// orientation the camera reports.
  void _updateOrientation() {
    final CameraController? camera = _camera;
    final DeviceOrientation ui = uiOrientation(
      camera?.value.deviceOrientation ?? DeviceOrientation.portraitUp,
      _uiShape,
    );
    if (ui == _ui) {
      return;
    }
    _ui = ui;
    if (camera != null && _ios) {
      // iOS turns the frames to the device orientation; keep them in the
      // UI's, so that a portrait-only app does not show a sideways preview
      // when the phone is turned.
      unawaited(camera.lockCaptureOrientation(ui).catchError((Object _) {}));
    }
    _updatePreview();
  }

  /// Opening and closing cameras, one at a time across all sources: a
  /// scanner rebuilt in a new place (a phone turned to landscape) opens
  /// the camera while the old one is still closing it, and on iOS the
  /// camera plugin's `initialize` then never finishes.
  static final CameraTurns _turns = CameraTurns();

  @override
  Future<List<ScannerCamera>> cameras() async {
    final List<CameraDescription> all;
    try {
      all = await availableCameras();
    } on Object {
      return const <ScannerCamera>[];
    }
    if (!_android && !_ios) {
      return <ScannerCamera>[for (final CameraDescription c in all) _named(c)];
    }
    // Phones: the main camera of each side; their other lenses are reached
    // by zooming.
    final CameraDescription? back = _mainCamera(all, CameraFacing.back);
    final CameraDescription? front = _mainCamera(all, CameraFacing.front);
    return <ScannerCamera>[
      if (back != null && back.lensDirection == CameraLensDirection.back)
        _named(back),
      if (front != null) _named(front),
    ];
  }

  /// [camera] as [cameras] lists it.
  static ScannerCamera _named(CameraDescription camera) => ScannerCamera(
    camera.name,
    // camera_desktop names a camera "FaceTime HD Camera (its id)"; phones
    // give their cameras ids only.
    name: _android || _ios
        ? null
        : camera.name.replaceFirst(RegExp(r'\s*\([^()]*\)$'), ''),
    facing: _facingOf(camera),
  );

  static CameraFacing? _facingOf(CameraDescription camera) =>
      switch (camera.lensDirection) {
        CameraLensDirection.back => CameraFacing.back,
        CameraLensDirection.front => CameraFacing.front,
        CameraLensDirection.external => null,
      };

  @override
  Future<CameraCapabilities> open(
    CameraFacing facing,
    CameraResolution resolution, {
    CameraLens lens = CameraLens.main,
    String? cameraId,
  }) => _turns.run(() async {
    // A camera still open is not left behind.
    await _close();
    return _open(facing, resolution, lens, cameraId);
  });

  /// How much of the main camera's view an iPhone's ultra-wide camera shows
  /// at zoom 1: Apple's multi-camera devices switch between them at zoom 2.
  static const double _iosUltraWide = 0.5;

  Future<CameraCapabilities> _open(
    CameraFacing asked,
    CameraResolution resolution,
    CameraLens lens,
    String? cameraId,
  ) async {
    final List<CameraDescription> cameras;
    try {
      cameras = await availableCameras();
    } on CameraException catch (e) {
      throw cameraError(e.code, e.description);
    } on MissingPluginException {
      throw const CameraUnsupportedException(
        'No camera plugin for this platform',
      );
    }
    // The camera chosen by its id, while it is there: its side is the one
    // whose lenses count.
    final CameraDescription? chosen = cameraId == null
        ? null
        : cameras
              .where((CameraDescription c) => c.name == cameraId)
              .firstOrNull;
    final CameraFacing facing =
        (chosen == null ? null : _facingOf(chosen)) ?? asked;
    final CameraLensDirection wanted = facing == CameraFacing.back
        ? CameraLensDirection.back
        : CameraLensDirection.front;
    final List<CameraDescription> side = <CameraDescription>[
      for (final CameraDescription c in cameras)
        if (c.lensDirection == wanted) c,
    ];
    // iOS lists each lens of a side as a camera of its own: the wide one is
    // the main camera.
    final CameraDescription? wide = side
        .where((CameraDescription c) => c.lensType == CameraLensType.wide)
        .firstOrNull;
    final CameraDescription? ultra = side
        .where((CameraDescription c) => c.lensType == CameraLensType.ultraWide)
        .firstOrNull;
    final CameraDescription? tele = side
        .where((CameraDescription c) => c.lensType == CameraLensType.telephoto)
        .firstOrNull;
    // The telephoto camera's zoom differs between models (3×, 4×, 5×): iOS
    // knows it.
    final double? teleZoom = _ios && wide != null && tele != null
        ? IosLens.telephotoZoom(back: facing == CameraFacing.back)
        : null;
    final CameraDescription? description =
        switch (lens) {
          CameraLens.main => chosen,
          CameraLens.ultraWide => ultra,
          CameraLens.telephoto => teleZoom == null ? null : tele,
        } ??
        _mainCamera(cameras, facing);
    if (description == null) {
      throw CameraNotFoundException(
        cameras.isEmpty ? 'No camera available' : 'No ${facing.name} camera',
      );
    }
    if (!CameraPlatform.instance.supportsImageStreaming()) {
      throw const CameraUnsupportedException(
        'The camera plugin of this platform sends no frames to scan',
      );
    }
    final CameraController camera = CameraController(
      description,
      switch (resolution) {
        CameraResolution.sd => ResolutionPreset.medium,
        CameraResolution.hd => ResolutionPreset.high,
        CameraResolution.fullHd => ResolutionPreset.veryHigh,
      },
      enableAudio: false,
      // The Y plane comes first; desktop cameras send BGRA whatever is asked.
      imageFormatGroup: ImageFormatGroup.yuv420,
    );
    try {
      await camera.initialize();
      _ui = uiOrientation(camera.value.deviceOrientation, _uiShape);
      if (_ios) {
        await camera.lockCaptureOrientation(_ui);
      }
      // A new camera counts its frames anew.
      _received = 0;
      _taken = 0;
      await camera.startImageStream(_onImage);
    } on CameraException catch (e) {
      await camera.dispose();
      throw cameraError(e.code, e.description);
    } on Object {
      await camera.dispose();
      rethrow;
    }
    _camera = camera;
    _description = description;
    if (_ios) {
      _lens = IosLens.open(description.name);
    }
    camera.addListener(_updateOrientation);
    camera.addListener(_checkError);
    _failure = null;
    try {
      // Every error, not only the first one the controller keeps.
      _errors = CameraPlatform.instance
          .onCameraError(camera.cameraId)
          .listen(
            (CameraErrorEvent e) => _onError(e.description),
            onError: (Object _) {},
          );
    } on Object {
      // Not offered: the controller's first error is all there is.
    }
    _updatePreview();
    double minZoom = 1;
    double maxZoom = 1;
    try {
      minZoom = await camera.getMinZoomLevel();
      maxZoom = await camera.getMaxZoomLevel();
    } on Object {
      // Not supported (desktop): no zoom.
    }
    double minExposure = 0;
    double maxExposure = 0;
    if (_android || _ios) {
      try {
        minExposure = await camera.getMinExposureOffset();
        maxExposure = await camera.getMaxExposureOffset();
      } on Object {
        // Not supported: no exposure compensation.
      }
    }
    return CameraCapabilities(
      hasTorch:
          (_android || _ios) &&
          description.lensDirection == CameraLensDirection.back,
      minZoom: minZoom,
      maxZoom: maxZoom < minZoom ? minZoom : maxZoom,
      ultraWide: _ios && wide != null && ultra != null ? _iosUltraWide : null,
      telephoto: teleZoom,
      hasOtherFacing: switch (_mainCamera(
        cameras,
        facing == CameraFacing.back ? CameraFacing.front : CameraFacing.back,
      )) {
        final CameraDescription other => other.name != description.name,
        null => false,
      },
      // The main camera of the side for another lens: the one chosen.
      camera: _named(
        lens == CameraLens.main
            ? description
            : _mainCamera(cameras, facing) ?? description,
      ),
      // camera_desktop shows every webcam mirrored.
      previewMirrored:
          !(_android || _ios) ||
          description.lensDirection == CameraLensDirection.front,
      minExposureOffset: minExposure,
      maxExposureOffset: maxExposure < minExposure ? minExposure : maxExposure,
    );
  }

  /// The camera [open] uses for [facing]: the wide one of that side (iOS
  /// lists each lens as a camera of its own), any camera of it, and for the
  /// back camera any camera at all (desktop webcams are "external" or
  /// "front").
  static CameraDescription? _mainCamera(
    List<CameraDescription> cameras,
    CameraFacing facing,
  ) {
    final CameraLensDirection wanted = facing == CameraFacing.back
        ? CameraLensDirection.back
        : CameraLensDirection.front;
    final List<CameraDescription> side = <CameraDescription>[
      for (final CameraDescription c in cameras)
        if (c.lensDirection == wanted) c,
    ];
    return side
            .where((CameraDescription c) => c.lensType == CameraLensType.wide)
            .firstOrNull ??
        side.firstOrNull ??
        (facing == CameraFacing.back ? cameras.firstOrNull : null);
  }

  @override
  void setFramesWanted(bool wanted) {
    if (wanted == _framesWanted) {
      return;
    }
    _framesWanted = wanted;
    _matchFrames();
  }

  /// Starts or stops the plugin's frame stream to match [_framesWanted], in
  /// turn with opening and closing. The stream stops only after the first
  /// frame: on iOS the preview's shape is known from it.
  void _matchFrames() {
    if (_turningFrames) {
      return;
    }
    _turningFrames = true;
    unawaited(
      _turns.run(() async {
        _turningFrames = false;
        final CameraController? camera = _camera;
        if (camera == null) {
          return;
        }
        final bool streaming = camera.value.isStreamingImages;
        try {
          if (_framesWanted && !streaming) {
            // camera_desktop 2.0.0 on Windows and Linux hands out the last
            // frame from before the stop as the first frame of the new
            // stream: its shared buffer keeps it, and the poller starts
            // anew. A code that has left the view is found once more.
            await camera.startImageStream(_onImage);
          } else if (!_framesWanted && streaming && _latest != null) {
            await camera.stopImageStream();
            // A frame from before the pause is not handed out after it.
            _taken = _received;
          }
        } on CameraException catch (e) {
          debugPrint('flutter_zxing: could not turn the frames: $e');
        }
      }),
    );
  }

  void _onImage(CameraImage image) {
    final CameraImage? previous = _latest;
    _latest = image;
    _latestAt = cameraClock.elapsedMicroseconds;
    _received++;
    // On iOS the preview shows these very buffers, so their shape decides
    // how it is turned.
    if (_ios &&
        (previous == null ||
            previous.width != image.width ||
            previous.height != image.height)) {
      _updatePreview();
    }
    final Completer<void>? waiter = _waiter;
    _waiter = null;
    waiter?.complete();
    if (!_framesWanted && previous == null) {
      _matchFrames(); // the preview is known now
    }
  }

  @override
  Future<void> close() {
    // Frames stop being waited for at once; the camera closes in turn.
    final Completer<void>? waiter = _waiter;
    _waiter = null;
    waiter?.complete();
    return _turns.run(_close);
  }

  // Nothing besides the camera.
  @override
  void dispose() {}

  Future<void> _close() async {
    final CameraController? camera = _camera;
    _camera = null;
    _description = null;
    unawaited(_errors?.cancel());
    _errors = null;
    _lens?.release();
    _lens = null;
    _latest = null;
    _preview.value = null;
    final Completer<void>? waiter = _waiter;
    _waiter = null;
    waiter?.complete();
    if (camera != null) {
      camera.removeListener(_updateOrientation);
      camera.removeListener(_checkError);
      try {
        if (camera.value.isStreamingImages) {
          await camera.stopImageStream();
        }
      } on Object {
        // Disposing stops it anyway.
      }
      await camera.dispose();
    }
  }

  /// A camera error reported after the camera opened that ends it: on
  /// Android another app taking the camera. Thrown by [nextFrame].
  ScannerException? _failure;

  /// The camera's errors, and how many came.
  StreamSubscription<CameraErrorEvent>? _errors;
  int _errorCount = 0;

  /// The first error, as the controller keeps it: where the platform offers
  /// no stream of errors.
  void _checkError() {
    final String? error = _camera?.value.errorDescription;
    if (error != null && _errors == null) {
      _onError(error);
    }
  }

  void _onError(String error) {
    _errorCount++;
    if (_failure != null) {
      return;
    }
    final ScannerException failure = cameraError('cameraError', error);
    if (failure is CameraInUseException) {
      _failure = failure;
      final Completer<void>? waiter = _waiter;
      _waiter = null;
      waiter?.complete();
    }
  }

  @override
  Future<CameraFrame?> nextFrame() async {
    while (true) {
      final CameraDescription? description = _description;
      if (_camera == null || description == null) {
        return null;
      }
      final ScannerException? failure = _failure;
      if (failure != null) {
        throw failure;
      }
      final CameraImage? image = _latest;
      if (image != null && _received != _taken) {
        final int dropped = _taken == 0 ? 0 : _received - _taken - 1;
        _taken = _received;
        return _NativeFrame(
          image,
          _transformOf(Size(image.width.toDouble(), image.height.toDouble())),
          arrivalMicros: _latestAt,
          dropped: dropped,
          // iOS mirrors the front camera's frames themselves; flipped back,
          // codes that are not read mirrored (Data Matrix) are read too.
          mirrored:
              _ios && description.lensDirection == CameraLensDirection.front,
        );
      }
      await (_waiter ??= Completer<void>()).future;
    }
  }

  void _updatePreview() {
    if (_description == null) {
      _preview.value = null;
      return;
    }
    if (_ios) {
      // Known from the first frame on (see _transformOf).
      final CameraImage? image = _latest;
      _preview.value = image == null
          ? null
          : _transformOf(Size(image.width.toDouble(), image.height.toDouble()));
      return;
    }
    final Size? size = _camera?.value.previewSize;
    _preview.value = size == null ? null : _transformOf(size);
  }

  /// How a frame (and the preview) of [size] as delivered is shown.
  FrameTransform _transformOf(Size size) {
    final CameraDescription description = _description!;
    final bool front = description.lensDirection == CameraLensDirection.front;
    if (_android) {
      // Frames come in the sensor's orientation; the preview turns them
      // (and mirrors the front camera) as Android's camera formula says.
      return FrameTransform(
        size,
        rotation: androidFrameRotation(
          sensorOrientation: description.sensorOrientation,
          ui: _ui,
          front: front,
        ),
        mirrored: front,
      );
    }
    if (_ios) {
      // iOS turns the frames to the locked capture orientation itself (and
      // mirrors the front camera), and the preview shows those frames as
      // they are. Except when the connection cannot be turned: the front
      // camera of an iPhone 17 Pro Max sends landscape frames to a portrait
      // UI. So the frame's shape decides, not the orientation asked for
      // (rule 5 of the prototype); this preview then turns them too.
      return FrameTransform(size, rotation: iosFrameRotation(size, _ui));
    }
    return FrameTransform(size, mirrored: _windows && _previewFlipped);
  }

  /// Whether the preview is flipped in Flutter and the frames are not:
  /// camera_desktop 2 on Windows. Since 3.0, as on macOS and Linux, both are
  /// mirrored at the source.
  bool get _previewFlipped {
    final CameraController? camera = _camera;
    return camera != null &&
        camera.value.isInitialized &&
        camera.buildPreview() is Transform;
  }

  @override
  Widget buildPreview() {
    final CameraController? camera = _camera;
    if (camera == null) {
      return const SizedBox.shrink();
    }
    final int rotation = _ios ? (_preview.value?.rotation ?? 0) : 0;
    // Android's preview turns itself; on iOS a frame the system did not turn
    // is turned here, as the scanner turns its frames.
    return rotation == 0
        ? CameraPreview(camera)
        : RotatedBox(
            quarterTurns: rotation ~/ 90,
            child: CameraPreview(camera),
          );
  }

  @override
  Future<void> setTorch(bool on) async {
    final CameraController? camera = _camera;
    if (camera == null) {
      return;
    }
    final int errors = _errorCount;
    try {
      await camera.setFlashMode(on ? FlashMode.torch : FlashMode.off);
    } on CameraException catch (e) {
      throw cameraError(e.code, e.description);
    }
    if (on && _android) {
      // CameraX reports a torch it could not switch only as a camera error,
      // which arrives after the call.
      await Future<void>.delayed(Duration.zero);
      if (_errorCount != errors) {
        throw const CameraUnsupportedException('The camera has no torch');
      }
    }
  }

  @override
  Future<void> setZoom(double zoom) async {
    try {
      await _camera?.setZoomLevel(zoom);
    } on Object {
      // The camera rejected the value, or cannot zoom: keep the current
      // zoom.
    }
  }

  @override
  Future<void> setExposureOffset(double offset) async {
    try {
      await _camera?.setExposureOffset(offset);
    } on Object {
      // Not supported, or closed meanwhile.
    }
  }

  @override
  Future<void> setFocusPoint(Offset point, {bool lock = false}) async {
    final CameraController? camera = _camera;
    if (camera == null) {
      return;
    }
    // Not every camera can focus or meter on a point: each is tried.
    final Offset at = _ios
        ? iosPluginPoint(point, ui: _ui, device: IosLens.deviceOrientation())
        : point;
    try {
      await camera.setFocusPoint(at);
    } on Object {
      // A fixed focus.
    }
    try {
      await camera.setExposurePoint(at);
    } on Object {
      // No metering on a point.
    }
  }

  @override
  LensFocus? lensFocus() => _lens?.focus;
}

final class _NativeFrame extends CameraFrame {
  _NativeFrame(
    this._image,
    this.transform, {
    required this.arrivalMicros,
    required this.dropped,
    this.mirrored = false,
  });

  @override
  final int arrivalMicros;

  @override
  final int dropped;

  final CameraImage _image;

  @override
  final bool mirrored;

  @override
  final FrameTransform transform;

  @override
  PixelBuffer? get pixels {
    final Plane plane = _image.planes.first;
    return PixelBuffer(
      plane.bytes,
      width: _image.width,
      height: _image.height,
      layout: _layout,
      rowStride: plane.bytesPerRow,
    );
  }

  @override
  FrameColors? get colors {
    final List<Plane> planes = _image.planes;
    if (_image.format.group != ImageFormatGroup.yuv420 || planes.length < 2) {
      return super.colors;
    }
    // Android sends three planes; iOS two, the colors alternating in video
    // range.
    final bool alternating = planes.length == 2;
    final Plane u = planes[1];
    return FrameColors(
      planes.first.bytes,
      width: _image.width,
      height: _image.height,
      stride: planes.first.bytesPerRow,
      u: u.bytes,
      v: alternating ? u.bytes : planes[2].bytes,
      vOffset: alternating ? 1 : 0,
      chromaStride: u.bytesPerRow,
      chromaPixelStride: u.bytesPerPixel ?? (alternating ? 2 : 1),
      limitedRange: alternating,
    );
  }

  PixelLayout get _layout => switch (_image.format.group) {
    ImageFormatGroup.yuv420 || ImageFormatGroup.nv21 => PixelLayout.luminance,
    // camera_desktop 1.x sends RGBA on Linux and Windows while labelling
    // it bgra8888; the byte order it used is only in `raw`.
    ImageFormatGroup.bgra8888 =>
      _image.format.raw == 'RGBA' ? PixelLayout.rgba : PixelLayout.bgra,
    ImageFormatGroup.jpeg ||
    ImageFormatGroup.unknown => throw CameraFailureException(
      'The camera sends ${_image.format.group.name} frames, which cannot '
      'be scanned',
    ),
  };

  @override
  Future<EngineReadResult> read(
    BarcodeEngine engine,
    Rect? crop,
    EngineReadOptions options,
  ) {
    final PixelLayout layout = _layout;
    final Plane plane = _image.planes.first;
    return engine.readPixels(
      PixelBuffer(
        plane.bytes,
        width: _image.width,
        height: _image.height,
        layout: layout,
        rowStride: plane.bytesPerRow,
        crop: crop,
      ),
      options,
      mirrored: mirrored,
    );
  }
}
