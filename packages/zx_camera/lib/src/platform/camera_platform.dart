import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../camera/camera_config.dart';
import '../camera/camera_device.dart';
import '../camera/camera_exception.dart';
import '../camera/camera_permission.dart';
import '../camera/camera_state.dart';
import '../frames/frame_geometry.dart';
import 'pigeon_camera_platform.dart';
import 'web_camera_platform_none.dart'
    if (dart.library.js_interop) 'web_camera_platform.dart';

/// The cameras of a platform.
abstract interface class CameraPlatform {
  static final CameraPlatform _default =
      webCameraPlatform() ??
      switch (defaultTargetPlatform) {
        TargetPlatform.android ||
        TargetPlatform.iOS ||
        TargetPlatform.macOS ||
        TargetPlatform.windows ||
        TargetPlatform.linux when !kIsWeb => PigeonCameraPlatform(),
        _ => const _NoCameraPlatform(),
      };

  static CameraPlatform? _replacement;

  /// The platform.
  static CameraPlatform get instance => _replacement ?? _default;

  /// Replaces the platform by another one, or by itself again.
  static set replacement(CameraPlatform? platform) => _replacement = platform;

  /// Whether there is an implementation.
  bool get isSupported;

  /// Whether cameras stop while the app is in the background.
  bool get stopsInBackground;

  /// See `ZxCamera.devices`.
  Future<List<ZxCameraDevice>> devices();

  /// See `ZxCamera.deviceChanges`.
  Stream<List<ZxCameraDevice>> get deviceChanges;

  /// See `ZxCamera.checkPermission`.
  Future<ZxCameraPermission> checkPermission();

  /// See `ZxCamera.requestPermission`.
  Future<ZxCameraPermission> requestPermission();

  /// See `ZxCamera.openSettings`.
  Future<void> openSettings();

  /// Chooses a device and its mode, without turning it on. If this succeeds,
  /// [session] is the platform's.
  ///
  /// This and [PlatformCamera.start] are called for one camera at a time, when
  /// no other runs.
  Future<PlatformCamera> open(
    ZxCameraConfig config,
    int session,
    PlatformCameraListener listener,
  );
}

/// An opened camera of a platform.
abstract interface class PlatformCamera {
  /// The device, with the limits of the mode it was opened in.
  ZxCameraDevice get device;

  /// How the frames look at first.
  CameraView get view;

  /// Turns the camera on. Completes when frames come, or when the system does
  /// not let it run, of which the listener knows by then. If this throws, the
  /// camera is off.
  Future<void> start(CameraControls controls);

  /// Turns the camera off: no frames any more, and no interruption.
  Future<void> stop();

  /// Stops the camera and lets go of everything. Calls that have not completed
  /// do so by then.
  Future<void> close();

  /// Whether a task wants frames: while none does, the camera may make none
  /// for the session, and the preview goes on alone. Until this is called they
  /// are wanted. Any time before [close], whether the camera is on or not.
  Future<void> setFrames(bool wanted);

  /// Like the other controls, only while the camera is on and the system lets
  /// it run. After an interruption it is given all of them again.
  Future<void> setZoom(double zoom);

  /// Turns the torch on or off.
  Future<void> setTorch(bool on);

  /// Sets the exposure compensation.
  Future<void> setExposureOffset(double offset);

  /// Focuses on a point of the frame, in fractions of it; with [lock], holds
  /// focus and exposure there until the next call of this or [resetFocus].
  Future<void> focusAt(Offset point, {bool lock = false});

  /// Goes back to focusing on its own.
  Future<void> resetFocus();
}

/// Learns what happens to a [PlatformCamera].
abstract interface class PlatformCameraListener {
  /// The frames look different, or will when the camera is on.
  void onView(CameraView view);

  /// The system does not let the camera run; `null`: it runs again.
  void onInterruption(ZxCameraInterruption? interruption);

  /// The system turned the torch on or off, while the camera runs.
  void onTorch(bool on);

  /// The camera does not run any more, and is to be closed.
  void onError(ZxCameraException error);
}

/// The settings of a camera when it starts.
@immutable
final class CameraControls {
  /// Creates settings.
  const CameraControls({
    required this.zoom,
    required this.torch,
    required this.exposureOffset,
    this.focus,
    this.lockFocus = false,
  });

  /// See `ZxCamera.setZoom`.
  final double zoom;

  /// See `ZxCamera.setTorch`.
  final bool torch;

  /// See `ZxCamera.setExposureOffset`.
  final double exposureOffset;

  /// A point of the frame to focus on once, in fractions of it.
  final Offset? focus;

  /// Whether to lock focus and exposure on [focus].
  final bool lockFocus;
}

/// How frames look, and how to show them.
@immutable
final class CameraView {
  /// Creates a view.
  const CameraView(this.geometry, [this.texture]);

  /// The geometry of the frames.
  final ZxFrameGeometry geometry;

  /// The picture; `null` if there is none.
  final PreviewTexture? texture;

  @override
  bool operator ==(Object other) =>
      other is CameraView &&
      other.geometry == geometry &&
      other.texture == texture;

  @override
  int get hashCode => Object.hash(geometry, texture);
}

/// A texture with the picture.
@immutable
final class PreviewTexture {
  /// Creates a texture.
  const PreviewTexture(this.id, {this.rotation = 0, this.mirrored = false});

  /// Its number.
  final int id;

  /// Degrees to turn it clockwise.
  final int rotation;

  /// Whether to mirror it left to right when it has been turned.
  final bool mirrored;

  @override
  bool operator ==(Object other) =>
      other is PreviewTexture &&
      other.id == id &&
      other.rotation == rotation &&
      other.mirrored == mirrored;

  @override
  int get hashCode => Object.hash(id, rotation, mirrored);
}

const _unsupported = ZxCameraException(
  ZxCameraErrorCode.unsupported,
  'There is no camera implementation for this platform.',
);

/// Where there is no implementation.
final class _NoCameraPlatform implements CameraPlatform {
  const _NoCameraPlatform();

  @override
  bool get isSupported => false;

  @override
  bool get stopsInBackground => false;

  @override
  Future<List<ZxCameraDevice>> devices() async => const [];

  @override
  Stream<List<ZxCameraDevice>> get deviceChanges => const Stream.empty();

  @override
  Future<ZxCameraPermission> checkPermission() async => throw _unsupported;

  @override
  Future<ZxCameraPermission> requestPermission() async => throw _unsupported;

  @override
  Future<void> openSettings() async => throw _unsupported;

  @override
  Future<PlatformCamera> open(
    ZxCameraConfig config,
    int session,
    PlatformCameraListener listener,
  ) async => throw _unsupported;
}
