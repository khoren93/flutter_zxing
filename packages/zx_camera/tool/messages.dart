// The messages between Dart and the platforms. After editing this file, run, in
// tool/,
//   dart run pigeon --input messages.dart
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    basePath: '..',
    dartPackageName: 'zx_camera',
    dartOut: 'lib/src/platform/messages.g.dart',
    kotlinOut: 'android/src/main/kotlin/com/markosyan/zx_camera/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.markosyan.zx_camera'),
    swiftOut: 'darwin/zx_camera/Sources/zx_camera/Messages.g.swift',
    cppHeaderOut: 'windows/messages.g.h',
    cppSourceOut: 'windows/messages.g.cpp',
    cppOptions: CppOptions(namespace: 'zx_camera'),
    gobjectHeaderOut: 'linux/messages.g.h',
    gobjectSourceOut: 'linux/messages.g.cc',
    gobjectOptions: GObjectOptions(module: 'ZxCamera'),
  ),
)
enum FacingMessage { back, front, external }

class ModeMessage {
  ModeMessage(this.width, this.height, this.minFrameRate, this.maxFrameRate);

  int width;
  int height;
  double minFrameRate;
  double maxFrameRate;
}

class DeviceMessage {
  DeviceMessage(
    this.id,
    this.name,
    this.facing,
    this.modes,
    this.minZoom,
    this.maxZoom,
    this.lensZooms,
    this.hasTorch,
    this.canFocus,
    this.canLockFocus,
    this.minExposureOffset,
    this.maxExposureOffset,
  );

  String id;
  String name;
  FacingMessage facing;
  List<ModeMessage> modes;
  double minZoom;
  double maxZoom;
  List<double> lensZooms;
  bool hasTorch;
  bool canFocus;
  bool canLockFocus;
  double minExposureOffset;
  double maxExposureOffset;
}

enum PermissionMessage { granted, denied, blocked }

enum MirrorMessage { front, always, never }

class OpenMessage {
  OpenMessage(
    this.session,
    this.functions,
    this.facing,
    this.device,
    this.width,
    this.height,
    this.minFrameRate,
    this.maxFrameRate,
    this.mirror,
    this.preview,
    this.matchPreviewColors,
  );

  /// The address of a zxc_session, which is the platform's if this succeeds.
  int session;

  /// The address of a zxc_platform, for a plugin that cannot link the core;
  /// otherwise 0.
  int functions;

  /// One of these two.
  FacingMessage? facing;
  String? device;
  int width;
  int height;
  double minFrameRate;
  double maxFrameRate;
  MirrorMessage mirror;
  bool preview;

  /// Whether the preview gets frames in the matrix Flutter draws them with,
  /// copied where they are in another.
  bool matchPreviewColors;
}

/// The frames, and how to show them.
class ViewMessage {
  ViewMessage(
    this.width,
    this.height,
    this.rotation,
    this.mirrored,
    this.texture,
    this.textureRotation,
    this.textureMirrored,
  );

  /// As in zxc_frame.
  int width;
  int height;
  int rotation;
  bool mirrored;

  /// The texture of the preview, and how to turn it clockwise, then mirror it,
  /// to see the picture.
  int? texture;
  int textureRotation;
  bool textureMirrored;
}

class OpenedMessage {
  OpenedMessage(this.device, this.view);

  /// With the limits of the mode it was opened in.
  DeviceMessage device;
  ViewMessage view;
}

/// A point of the frame, in fractions.
class PointMessage {
  PointMessage(this.x, this.y);

  double x;
  double y;
}

class ControlsMessage {
  ControlsMessage(
    this.zoom,
    this.torch,
    this.exposureOffset,
    this.focus,
    this.lockFocus,
  );

  double zoom;
  bool torch;
  double exposureOffset;

  /// To focus on once, or to lock on.
  PointMessage? focus;

  /// Whether to lock focus and exposure on [focus].
  bool lockFocus;
}

enum InterruptionMessage { background, inUse, multitasking, systemPressure }

enum ErrorMessage {
  permissionDenied,
  notFound,
  disconnected,
  unsupported,
  failed,
}

/// Cameras have numbers, given by Dart. Errors have the name of an
/// [ErrorMessage] as their code. Only one camera at a time is being opened or
/// is on.
@HostApi()
abstract class ZxCameraHostApi {
  /// Closes all cameras: those of before a hot restart.
  @async
  void reset();

  @async
  List<DeviceMessage> devices();

  /// Whether to call [ZxCameraFlutterApi.devicesChanged].
  void watchDevices(bool watch);

  PermissionMessage checkPermission();

  @async
  PermissionMessage requestPermission();

  @async
  void openSettings();

  /// Chooses the device and its mode, without turning it on.
  @async
  OpenedMessage open(int camera, OpenMessage message);

  /// Turns the camera on. Completes when frames come, or when the system does
  /// not let it run, which [ZxCameraFlutterApi.interrupted] has told before. If
  /// this fails, the camera is off.
  @async
  void start(int camera, ControlsMessage controls);

  /// Turns the camera off: no frames any more, and no interruption. The texture
  /// keeps the last frame.
  @async
  void stop(int camera);

  /// Stops the camera and lets go of everything. Never fails. Calls that have
  /// not been answered are answered by then.
  @async
  void close(int camera);

  /// Whether a task wants frames: while none does, frames need not be made for
  /// the session, only for the preview. Until this comes they are wanted. Any
  /// time while the camera is open; ignored for one that is not.
  void setFrames(int camera, bool wanted);

  /// This and the following ones come only while the camera is on and the
  /// system lets it run. After an interruption they come again: nothing has to
  /// be kept meanwhile.
  @async
  void setZoom(int camera, double zoom);

  @async
  void setTorch(int camera, bool on);

  @async
  void setExposureOffset(int camera, double offset);

  /// Focuses and exposes on [point]; with [lock], holds them there until the
  /// next call of this or [resetFocus], whatever the scene does.
  @async
  void focusAt(int camera, PointMessage point, bool lock);

  @async
  void resetFocus(int camera);
}

@FlutterApi()
abstract class ZxCameraFlutterApi {
  void devicesChanged(List<DeviceMessage> devices);

  /// Also while the camera is off.
  void viewChanged(int camera, ViewMessage view);

  /// The system does not let the camera run; null: it runs again.
  void interrupted(int camera, InterruptionMessage? interruption);

  /// The system turned the torch off, or on, while the camera runs: not because
  /// it is being stopped or interrupted.
  void torchChanged(int camera, bool on);

  /// The camera does not run any more; it is going to be closed.
  void failed(int camera, ErrorMessage error, String? message);
}
