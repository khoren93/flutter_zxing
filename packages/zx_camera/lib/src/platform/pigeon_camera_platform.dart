import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../camera/camera_config.dart';
import '../camera/camera_device.dart';
import '../camera/camera_exception.dart';
import '../camera/camera_permission.dart';
import '../camera/camera_state.dart';
import '../core/core.dart';
import '../frames/frame_geometry.dart';
import 'camera_platform.dart';
import 'messages.g.dart';

/// The cameras of Android, iOS, macOS, Windows and Linux.
final class PigeonCameraPlatform implements CameraPlatform, ZxCameraFlutterApi {
  final ZxCameraHostApi _host = ZxCameraHostApi();
  final Map<int, PlatformCameraListener> _listeners = {};
  int _lastCamera = 0;

  /// Completes when there is nothing left of before a hot restart.
  late final Future<void> _ready = _host.reset();

  late final StreamController<List<ZxCameraDevice>> _deviceChanges =
      StreamController.broadcast(
        onListen: () {
          _listen();
          _host.watchDevices(true).ignore();
        },
        onCancel: () => _host.watchDevices(false).ignore(),
      );

  @override
  bool get isSupported => true;

  @override
  bool get stopsInBackground => switch (defaultTargetPlatform) {
    TargetPlatform.macOS ||
    TargetPlatform.windows ||
    TargetPlatform.linux => false,
    _ => true,
  };

  @override
  Future<List<ZxCameraDevice>> devices() async =>
      _devices(await _guard(_host.devices));

  @override
  Stream<List<ZxCameraDevice>> get deviceChanges => _deviceChanges.stream;

  @override
  Future<ZxCameraPermission> checkPermission() async =>
      _permission(await _guard(_host.checkPermission));

  @override
  Future<ZxCameraPermission> requestPermission() async =>
      _permission(await _guard(_host.requestPermission));

  @override
  Future<void> openSettings() => _guard(_host.openSettings);

  @override
  Future<PlatformCamera> open(
    ZxCameraConfig config,
    int session,
    PlatformCameraListener listener,
  ) async {
    _listen();
    await _guard(() => _ready);
    final camera = ++_lastCamera;
    _listeners[camera] = listener;
    try {
      final opened = await _guard(
        () => _host.open(
          camera,
          OpenMessage(
            session: session,
            functions: platformFunctions(),
            facing: switch (config.selector.facing) {
              ZxCameraFacing.back => FacingMessage.back,
              ZxCameraFacing.front => FacingMessage.front,
              ZxCameraFacing.external => FacingMessage.external,
              null => null,
            },
            device: config.selector.id,
            width: config.resolution.width,
            height: config.resolution.height,
            minFrameRate: config.frameRate.min,
            maxFrameRate: config.frameRate.max,
            mirror: switch (config.mirror) {
              ZxMirror.front => MirrorMessage.front,
              ZxMirror.always => MirrorMessage.always,
              ZxMirror.never => MirrorMessage.never,
            },
            preview: config.preview,
            matchPreviewColors: config.matchPreviewColors,
          ),
        ),
      );
      return _PigeonCamera(
        this,
        camera,
        _device(opened.device),
        _view(opened.view),
      );
    } on Object {
      _listeners.remove(camera);
      rethrow;
    }
  }

  /// Needs the binding, which a camera does not before it is used.
  void _listen() => ZxCameraFlutterApi.setUp(this);

  @override
  void devicesChanged(List<DeviceMessage> devices) =>
      _deviceChanges.add(_devices(devices));

  @override
  void viewChanged(int camera, ViewMessage view) =>
      _listeners[camera]?.onView(_view(view));

  @override
  void interrupted(int camera, InterruptionMessage? interruption) =>
      _listeners[camera]?.onInterruption(switch (interruption) {
        InterruptionMessage.background => ZxCameraInterruption.background,
        InterruptionMessage.inUse => ZxCameraInterruption.inUse,
        InterruptionMessage.multitasking => ZxCameraInterruption.multitasking,
        InterruptionMessage.systemPressure =>
          ZxCameraInterruption.systemPressure,
        null => null,
      });

  @override
  void torchChanged(int camera, bool on) => _listeners[camera]?.onTorch(on);

  @override
  void failed(int camera, ErrorMessage error, String? message) =>
      _listeners[camera]?.onError(
        ZxCameraException(_errorCode(error.name), message),
      );
}

final class _PigeonCamera implements PlatformCamera {
  const _PigeonCamera(this._platform, this._camera, this.device, this.view);

  final PigeonCameraPlatform _platform;
  final int _camera;

  ZxCameraHostApi get _host => _platform._host;

  @override
  final ZxCameraDevice device;

  @override
  final CameraView view;

  @override
  Future<void> start(CameraControls controls) {
    final focus = controls.focus;
    return _guard(
      () => _host.start(
        _camera,
        ControlsMessage(
          zoom: controls.zoom,
          torch: controls.torch,
          exposureOffset: controls.exposureOffset,
          focus: focus == null ? null : _point(focus),
          lockFocus: focus != null && controls.lockFocus,
        ),
      ),
    );
  }

  @override
  Future<void> stop() => _guard(() => _host.stop(_camera));

  @override
  Future<void> close() {
    _platform._listeners.remove(_camera);
    return _guard(() => _host.close(_camera));
  }

  @override
  Future<void> setFrames(bool wanted) =>
      _guard(() => _host.setFrames(_camera, wanted));

  @override
  Future<void> setZoom(double zoom) =>
      _guard(() => _host.setZoom(_camera, zoom));

  @override
  Future<void> setTorch(bool on) => _guard(() => _host.setTorch(_camera, on));

  @override
  Future<void> setExposureOffset(double offset) =>
      _guard(() => _host.setExposureOffset(_camera, offset));

  @override
  Future<void> focusAt(Offset point, {bool lock = false}) =>
      _guard(() => _host.focusAt(_camera, _point(point), lock));

  @override
  Future<void> resetFocus() => _guard(() => _host.resetFocus(_camera));
}

/// Turns the errors of the platform into exceptions of this package.
Future<T> _guard<T>(Future<T> Function() call) async {
  try {
    return await call();
  } on PlatformException catch (error) {
    throw ZxCameraException(_errorCode(error.code), error.message);
  }
}

ZxCameraErrorCode _errorCode(String name) => switch (name) {
  'permissionDenied' => ZxCameraErrorCode.permissionDenied,
  'notFound' => ZxCameraErrorCode.notFound,
  'disconnected' => ZxCameraErrorCode.disconnected,
  // The code of pigeon if nobody is there to answer.
  'unsupported' || 'channel-error' => ZxCameraErrorCode.unsupported,
  _ => ZxCameraErrorCode.failed,
};

ZxCameraPermission _permission(PermissionMessage message) => switch (message) {
  PermissionMessage.granted => ZxCameraPermission.granted,
  PermissionMessage.denied => ZxCameraPermission.denied,
  PermissionMessage.blocked => ZxCameraPermission.blocked,
};

List<ZxCameraDevice> _devices(List<DeviceMessage> messages) =>
    List.unmodifiable(messages.map(_device));

ZxCameraDevice _device(DeviceMessage message) => ZxCameraDevice(
  id: message.id,
  name: message.name,
  facing: switch (message.facing) {
    FacingMessage.back => ZxCameraFacing.back,
    FacingMessage.front => ZxCameraFacing.front,
    FacingMessage.external => ZxCameraFacing.external,
  },
  modes: List.unmodifiable([
    for (final mode in message.modes)
      ZxCameraMode(
        width: mode.width,
        height: mode.height,
        minFrameRate: mode.minFrameRate,
        maxFrameRate: mode.maxFrameRate,
      ),
  ]),
  minZoom: message.minZoom,
  maxZoom: message.maxZoom,
  lensZooms: List.unmodifiable(message.lensZooms),
  hasTorch: message.hasTorch,
  canFocus: message.canFocus,
  canLockFocus: message.canLockFocus,
  minExposureOffset: message.minExposureOffset,
  maxExposureOffset: message.maxExposureOffset,
);

CameraView _view(ViewMessage message) {
  final texture = message.texture;
  return CameraView(
    ZxFrameGeometry(
      width: message.width,
      height: message.height,
      rotation: message.rotation,
      mirrored: message.mirrored,
    ),
    texture == null
        ? null
        : PreviewTexture(
            texture,
            rotation: message.textureRotation,
            mirrored: message.textureMirrored,
          ),
  );
}

PointMessage _point(Offset point) => PointMessage(x: point.dx, y: point.dy);
