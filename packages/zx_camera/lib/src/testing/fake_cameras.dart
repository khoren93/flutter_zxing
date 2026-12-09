import 'dart:async';

import 'package:flutter/painting.dart';

import '../camera/camera_config.dart';
import '../camera/camera_device.dart';
import '../camera/camera_exception.dart';
import '../camera/camera_permission.dart';
import '../camera/camera_state.dart';
import '../core/core.dart';
import '../frames/frame.dart';
import '../frames/frame_geometry.dart';
import '../platform/camera_platform.dart';

/// Cameras for tests, which take the place of those of the device.
///
/// ```dart
/// TestWidgetsFlutterBinding.ensureInitialized();
/// final cameras = ZxFakeCameras()..install();
/// addTearDown(cameras.uninstall);
///
/// final camera = ZxCamera();
/// addTearDown(camera.dispose);
/// await camera.open();
/// final task = camera.process(meanBrightness);
/// await task.started;
/// final brightness = task.results.first;
/// cameras.submit(frame);
/// expect(await brightness, closeTo(0.5, 0.01));
/// ```
///
/// Frames are processed in native code and other isolates, for which time in a
/// `testWidgets` stands still: wait for results in `tester.runAsync`.
final class ZxFakeCameras {
  /// Creates cameras that look like [devices] and allow everything.
  ZxFakeCameras({List<ZxCameraDevice> devices = defaultDevices})
    : _devices = devices;

  /// A back camera that can do everything, and a front camera that cannot.
  static const List<ZxCameraDevice> defaultDevices = [
    ZxCameraDevice(
      id: 'back',
      name: 'Back',
      facing: ZxCameraFacing.back,
      minZoom: 0.5,
      maxZoom: 10,
      lensZooms: [0.5, 1, 3],
      hasTorch: true,
      canFocus: true,
      canLockFocus: true,
      minExposureOffset: -2,
      maxExposureOffset: 2,
    ),
    ZxCameraDevice(id: 'front', name: 'Front', facing: ZxCameraFacing.front),
  ];

  late final _FakePlatform _platform = _FakePlatform(this);
  final StreamController<List<ZxCameraDevice>> _deviceChanges =
      StreamController.broadcast();
  List<ZxCameraDevice> _devices;
  final Set<_FakeCamera> _opened = {};
  _FakeCamera? _running;

  /// Whether the app may use the camera.
  ZxCameraPermission permission = ZxCameraPermission.granted;

  /// What the user answers when asked for the camera.
  ZxCameraPermission answer = ZxCameraPermission.granted;

  /// What opening a camera throws.
  ZxCameraException? openError;

  /// What turning a camera on throws.
  ZxCameraException? startError;

  /// Degrees to turn the frames clockwise; see [rotate].
  int _rotation = 90;

  /// How often the user was asked for the camera.
  int permissionRequests = 0;

  /// How often the settings were opened.
  int openedSettings = 0;

  /// Puts these in the place of the cameras of the device.
  void install() => CameraPlatform.replacement = _platform;

  /// Puts the cameras of the device back.
  void uninstall() => CameraPlatform.replacement = null;

  /// The cameras. Setting them is connecting and disconnecting cameras: a
  /// camera that is open on a device that goes is disconnected.
  List<ZxCameraDevice> get devices => _devices;

  set devices(List<ZxCameraDevice> devices) {
    _devices = devices;
    for (final camera in _opened.toList()) {
      if (!devices.any((device) => device.id == camera.device.id)) {
        camera.listener.onError(
          ZxCameraException(
            ZxCameraErrorCode.disconnected,
            '${camera.device.name} was disconnected.',
          ),
        );
      }
    }
    _deviceChanges.add(devices);
  }

  /// The camera that is on, or that the system does not let run.
  ZxCameraDevice? get running => _running?.device;

  /// The zoom of the camera that is on.
  double? get zoom => _running?.controls.zoom;

  /// Whether the torch of the camera is on.
  bool get torch => _running?.controls.torch ?? false;

  /// The exposure compensation of the camera that is on.
  double? get exposureOffset => _running?.controls.exposureOffset;

  /// The point of the frame the camera focuses on, in fractions of it.
  Offset? get focus => _running?.controls.focus;

  /// Whether the camera that is on holds focus and exposure on [focus].
  bool get focusLocked => _running?.controls.lockFocus ?? false;

  /// Whether the camera that is on makes frames: only while a processor or a
  /// stream of images wants them. Otherwise it shows only the preview.
  bool get makesFrames => _running?.frames ?? false;

  /// Hands a frame to the processors of the camera that is on, or to nobody:
  /// nothing happens unless it [makesFrames].
  void submit(ZxFrame frame) {
    final camera = _running;
    if (camera != null && camera.interruption == null && camera.frames) {
      submitCopy(camera.session, frame);
    }
  }

  /// Turns the device.
  void rotate(int rotation) {
    _rotation = rotation;
    for (final camera in _opened.toList()) {
      camera.listener.onView(camera.view);
    }
  }

  /// The system does not let the camera run any more.
  void interrupt(ZxCameraInterruption interruption) {
    final camera = _running;
    if (camera != null) {
      stopSession(camera.session);
      camera
        ..interruption = interruption
        ..listener.onInterruption(interruption);
    }
  }

  /// The system lets the camera run again.
  void endInterruption() {
    final camera = _running;
    if (camera != null) {
      startSession(camera.session);
      camera
        ..interruption = null
        ..listener.onInterruption(null);
    }
  }

  /// The system turns the torch off.
  void turnTorchOff() {
    final camera = _running;
    if (camera != null) {
      camera
        ..set(torch: false)
        ..listener.onTorch(false);
    }
  }

  /// The camera fails.
  void fail(ZxCameraException error) => _running?.listener.onError(error);
}

final class _FakePlatform implements CameraPlatform {
  _FakePlatform(this._cameras);

  final ZxFakeCameras _cameras;

  @override
  bool get isSupported => true;

  @override
  bool get stopsInBackground => true;

  @override
  Future<List<ZxCameraDevice>> devices() async => _cameras.devices;

  @override
  Stream<List<ZxCameraDevice>> get deviceChanges =>
      _cameras._deviceChanges.stream;

  @override
  Future<ZxCameraPermission> checkPermission() async => _cameras.permission;

  @override
  Future<ZxCameraPermission> requestPermission() async {
    _cameras.permissionRequests++;
    return _cameras.permission = _cameras.answer;
  }

  @override
  Future<void> openSettings() async {
    _cameras.openedSettings++;
  }

  @override
  Future<PlatformCamera> open(
    ZxCameraConfig config,
    int session,
    PlatformCameraListener listener,
  ) async {
    if (_cameras.openError case final error?) {
      throw error;
    }
    final camera = _FakeCamera(
      _cameras,
      config,
      _choose(config),
      session,
      listener,
    );
    _cameras._opened.add(camera);
    return camera;
  }

  ZxCameraDevice _choose(ZxCameraConfig config) {
    final selector = config.selector;
    ZxCameraDevice? chosen;
    for (final device in _cameras.devices.reversed) {
      if (selector.id == null
          ? device.facing == selector.facing
          : device.id == selector.id) {
        chosen = device;
      }
    }
    if (chosen == null && selector.id == null && _cameras.devices.isNotEmpty) {
      chosen = _cameras.devices.first;
    }
    return chosen ??
        (throw const ZxCameraException(ZxCameraErrorCode.notFound));
  }
}

final class _FakeCamera implements PlatformCamera {
  _FakeCamera(
    this._cameras,
    this._config,
    this.device,
    this.session,
    this.listener,
  );

  final ZxFakeCameras _cameras;
  final ZxCameraConfig _config;
  final int session;
  final PlatformCameraListener listener;

  CameraControls controls = const CameraControls(
    zoom: 1,
    torch: false,
    exposureOffset: 0,
  );
  ZxCameraInterruption? interruption;

  /// Whether a task wants frames.
  bool frames = true;

  @override
  final ZxCameraDevice device;

  @override
  CameraView get view {
    final mirrored = switch (_config.mirror) {
      ZxMirror.always => true,
      ZxMirror.never => false,
      ZxMirror.front => device.facing == ZxCameraFacing.front,
    };
    return CameraView(
      ZxFrameGeometry(
        width: _config.resolution.width,
        height: _config.resolution.height,
        rotation: _cameras._rotation,
        mirrored: mirrored,
      ),
      _config.preview
          ? PreviewTexture(0, rotation: _cameras._rotation, mirrored: mirrored)
          : null,
    );
  }

  void set({
    double? zoom,
    bool? torch,
    double? exposureOffset,
    Offset? focus,
    bool? lockFocus,
  }) => controls = CameraControls(
    zoom: zoom ?? controls.zoom,
    torch: torch ?? controls.torch,
    exposureOffset: exposureOffset ?? controls.exposureOffset,
    focus: focus ?? controls.focus,
    lockFocus: lockFocus ?? controls.lockFocus,
  );

  @override
  Future<void> start(CameraControls controls) async {
    if (_cameras.startError case final error?) {
      throw error;
    }
    this.controls = controls;
    _cameras._running = this;
    startSession(session);
  }

  @override
  Future<void> stop() async => _stop();

  void _stop() {
    interruption = null;
    stopSession(session);
    if (_cameras._running == this) {
      _cameras._running = null;
    }
  }

  @override
  Future<void> close() async {
    _stop();
    _cameras._opened.remove(this);
    endSession(session);
  }

  @override
  Future<void> setFrames(bool wanted) async => frames = wanted;

  @override
  Future<void> setZoom(double zoom) async => set(zoom: zoom);

  @override
  Future<void> setTorch(bool on) async => set(torch: on);

  @override
  Future<void> setExposureOffset(double offset) async =>
      set(exposureOffset: offset);

  @override
  Future<void> focusAt(Offset point, {bool lock = false}) async =>
      set(focus: point, lockFocus: lock);

  @override
  Future<void> resetFocus() async => controls = CameraControls(
    zoom: controls.zoom,
    torch: controls.torch,
    exposureOffset: controls.exposureOffset,
  );
}
