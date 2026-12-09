import 'package:flutter/foundation.dart';

import '../frames/frame_geometry.dart';
import 'camera_device.dart';
import 'camera_exception.dart';

/// What a camera does.
///
/// It follows from two things: what the app asked for (closed, open or paused,
/// set only by the calls on `ZxCamera`) and what the system allows. Whatever
/// the system does in between, the camera comes back to what the app asked for
/// last.
enum ZxCameraStatus {
  /// Not open.
  closed,

  /// Asked to run, about to.
  opening,

  /// Delivering frames.
  running,

  /// Stopped by the app, whether or not the system would let it run. The camera
  /// is released to the system, which shows that it is off.
  paused,

  /// Asked to run, but the system does not let it: see
  /// [ZxCameraState.interruption]. Goes on by itself when the cause is gone.
  interrupted,

  /// Closed by an error: see [ZxCameraState.error]. Open it again to go on.
  failed,
}

/// Why the system does not let a camera run. More may be added: handle those
/// you do not know with `_`.
enum ZxCameraInterruption {
  /// The app is in the background. On a computer it is not while its windows
  /// are behind others, hidden or minimized.
  background,

  /// Another app or a call uses the camera, and does not share it.
  inUse,

  /// Another `ZxCamera` of this app was opened or resumed after this one. This
  /// one goes on when that one is closed, paused, fails or is disposed of, or
  /// when it is opened again itself.
  otherCamera,

  /// The app shares the screen with others, and the device does not allow a
  /// camera then (iPad).
  multitasking,

  /// The device is too hot or too busy.
  systemPressure,

  /// The camera was disconnected, such as a camera on a cable that was
  /// unplugged. It goes on when it is connected again; one chosen by where it
  /// looks also with another such camera.
  disconnected,
}

/// The state of a camera at a moment.
@immutable
final class ZxCameraState {
  /// Creates a state.
  const ZxCameraState({
    this.status = ZxCameraStatus.closed,
    this.device,
    this.geometry,
    this.zoom = 1,
    this.torch = false,
    this.exposureOffset = 0,
    this.focusLocked = false,
    this.interruption,
    this.error,
  });

  /// What the camera does.
  final ZxCameraStatus status;

  /// The camera that is open, and what it can do; `null` while none is: closed
  /// or failed, and also while it opens, the first time or anew after
  /// `ZxCamera.configure`.
  final ZxCameraDevice? device;

  /// Size of the frames now, and how they are shown; `null` while [device] is.
  /// Changes when the screen turns: a result with another
  /// [ZxFrameGeometry.rotation] is from before.
  final ZxFrameGeometry? geometry;

  /// The zoom.
  final double zoom;

  /// Whether the torch is on, or will be when the camera goes on. The system
  /// turns it off on its own, for example when the device gets hot.
  final bool torch;

  /// The exposure compensation, in EV.
  final double exposureOffset;

  /// Whether focus and exposure are locked on a point, or will be when the
  /// camera goes on: see `ZxCamera.focusAt`.
  final bool focusLocked;

  /// Why the camera does not run, while [ZxCameraStatus.interrupted].
  final ZxCameraInterruption? interruption;

  /// The error, while [ZxCameraStatus.failed].
  final ZxCameraException? error;

  /// Whether the camera runs: it shows the preview, and delivers frames to
  /// those that want them.
  bool get isRunning => status == ZxCameraStatus.running;

  @override
  bool operator ==(Object other) =>
      other is ZxCameraState &&
      other.status == status &&
      other.device == device &&
      other.geometry == geometry &&
      other.zoom == zoom &&
      other.torch == torch &&
      other.exposureOffset == exposureOffset &&
      other.focusLocked == focusLocked &&
      other.interruption == interruption &&
      other.error == error;

  @override
  int get hashCode => Object.hash(
    status,
    device,
    geometry,
    zoom,
    torch,
    exposureOffset,
    focusLocked,
    interruption,
    error,
  );

  @override
  String toString() =>
      'ZxCameraState(${status.name}, $device, $geometry, zoom: $zoom, '
      'torch: $torch, exposureOffset: $exposureOffset, '
      'focusLocked: $focusLocked, interruption: ${interruption?.name}, error: $error)';
}

/// The frames of a camera so far, over all the times it was open.
@immutable
final class ZxCameraStats {
  /// Creates stats.
  const ZxCameraStats({
    this.delivered = 0,
    this.lost = 0,
    this.held = 0,
    this.frameRate = 0,
  });

  /// Frames the camera delivered to processors and streams of images. It makes
  /// none while there are none, or all are turned off: then only the preview
  /// runs.
  final int delivered;

  /// Frames lost because processors held too many buffers of the camera: the
  /// rest are kept for the camera and the preview.
  final int lost;

  /// Frames processors hold right now.
  final int held;

  /// Frames per second delivered, over the last second.
  final double frameRate;

  @override
  bool operator ==(Object other) =>
      other is ZxCameraStats &&
      other.delivered == delivered &&
      other.lost == lost &&
      other.held == held &&
      other.frameRate == frameRate;

  @override
  int get hashCode => Object.hash(delivered, lost, held, frameRate);

  @override
  String toString() =>
      'ZxCameraStats(delivered: $delivered, lost: $lost, held: $held, '
      'frameRate: ${frameRate.toStringAsFixed(1)})';
}
