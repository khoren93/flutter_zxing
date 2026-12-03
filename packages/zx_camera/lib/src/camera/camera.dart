import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../frames/frame.dart';
import '../frames/frame_processor.dart';
import '../frames/frame_task.dart';
import '../frames/image.dart';
import '../frames/pixel_format.dart';
import 'camera_config.dart';
import 'camera_device.dart';
import 'camera_exception.dart';
import 'camera_permission.dart';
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
/// The first two read the frames where they are in memory. Several run at once,
/// each at its own speed: a slow one skips frames and slows down neither the
/// camera nor the preview. Frames they hold come out of a few buffers, so many
/// slow ones at a time take frames from each other; see [ZxCameraStats.lost].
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
  ZxCamera([ZxCameraConfig config = const ZxCameraConfig()]) : _config = config;

  // ignore: prefer_final_fields
  ZxCameraConfig _config;

  /// Whether there is a camera implementation for this platform: Android, iOS
  /// and macOS. Elsewhere [devices] is empty and [open] throws
  /// [ZxCameraErrorCode.unsupported].
  static bool get isSupported => throw UnimplementedError();

  /// The cameras of the device, the system's default one first. Needs no
  /// permission.
  static Future<List<ZxCameraDevice>> devices() => throw UnimplementedError();

  /// The cameras of the device whenever one is connected or disconnected.
  static Stream<List<ZxCameraDevice>> get deviceChanges =>
      throw UnimplementedError();

  /// Whether the app may use the camera, without asking the user.
  static Future<ZxCameraPermission> checkPermission() =>
      throw UnimplementedError();

  /// Asks the user for the camera if the system still does, and returns the
  /// answer. [open] does it on its own.
  static Future<ZxCameraPermission> requestPermission() =>
      throw UnimplementedError();

  /// Opens the app's page in the system's settings, where a
  /// [ZxCameraPermission.blocked] camera can be allowed.
  static Future<void> openSettings() => throw UnimplementedError();

  /// The time now on the clock of [ZxFrame.time]: the system's monotonic
  /// clock, shared by all isolates.
  static Duration get now => throw UnimplementedError();

  /// What the camera is, or will be, opened with. Change it with [configure].
  ZxCameraConfig get config => _config;

  /// What the camera does now.
  @override
  ZxCameraState get value => throw UnimplementedError();

  @override
  void addListener(VoidCallback listener) => throw UnimplementedError();

  @override
  void removeListener(VoidCallback listener) => throw UnimplementedError();

  /// The frames so far.
  ZxCameraStats get stats => throw UnimplementedError();

  /// Opens the camera; asks the user for the permission first if needed.
  ///
  /// Completes when the camera runs, or the system does not let it run yet, or
  /// it was closed meanwhile. Throws a [ZxCameraException] if it cannot be
  /// opened, which is also the [ZxCameraState.error].
  ///
  /// Resumes a paused camera, takes over from another `ZxCamera`, and does
  /// nothing if it runs already.
  Future<void> open() => throw UnimplementedError();

  /// Changes the [config]. An open camera is opened anew if it has to be; a
  /// paused one stays paused.
  ///
  /// Throws a [ZxCameraException] if the camera cannot be opened with it. It
  /// has failed then, and [config] is the new one.
  Future<void> configure(ZxCameraConfig config) => throw UnimplementedError();

  /// Stops the camera for a while: usually quicker to [resume] than to [open].
  /// The preview keeps the last frame until the app goes to the background.
  /// Processors finish the frame in work and get no other. Does nothing if it
  /// is not open.
  Future<void> pause() => throw UnimplementedError();

  /// Goes on after [pause]. Does nothing if it is not paused.
  Future<void> resume() => throw UnimplementedError();

  /// Releases the camera. Can be [open]ed again.
  Future<void> close() => throw UnimplementedError();

  /// Closes the camera for good and cancels its tasks.
  void dispose() => throw UnimplementedError();

  /// Zooms, between [ZxCameraDevice.minZoom] and [ZxCameraDevice.maxZoom]:
  /// values outside are cut to them.
  ///
  /// This goes for every control:
  ///
  ///  * It completes when the camera has accepted it. One replaced by a newer
  ///    one before that completes as well.
  ///  * It works from [open] on, also before the camera runs, while it is
  ///    paused and while it is interrupted: it takes effect when the camera
  ///    goes on. The values last until the camera is closed or is another
  ///    device.
  ///  * It throws a [ZxCameraException]: [ZxCameraErrorCode.notOpen] if the
  ///    camera is closed or has failed, and [ZxCameraErrorCode.unsupported] if
  ///    the device cannot do it at all (for zoom and exposure, if the limits
  ///    are equal).
  Future<void> setZoom(double zoom) => throw UnimplementedError();

  /// Turns the torch on or off.
  Future<void> setTorch(bool on) => throw UnimplementedError();

  /// Focuses on a [point] of the picture, in fractions of it, and exposes for
  /// it, as far as the device can. `ZxPreviewLayout.toPicture` gives the point
  /// of a tap.
  ///
  /// Lasts until [resetFocus], or until the scene changes or a few seconds have
  /// passed, as the platform does it.
  Future<void> focusAt(Offset point) => throw UnimplementedError();

  /// Goes back to focusing and exposing on its own.
  Future<void> resetFocus() => throw UnimplementedError();

  /// Makes the picture brighter or darker, in EV, between
  /// [ZxCameraDevice.minExposureOffset] and
  /// [ZxCameraDevice.maxExposureOffset]: values outside are cut to them.
  Future<void> setExposureOffset(double offset) => throw UnimplementedError();

  /// Runs [function] on the frames, in an isolate of its own.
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
  }) => throw UnimplementedError();

  /// Runs a processor with a state of its own on the frames, in an isolate of
  /// its own, where [create] is called.
  ///
  /// ```dart
  /// final task = camera.addProcessor(FaceDetector.new, maxRate: 10);
  /// ```
  ZxFrameTask<R> addProcessor<R extends Object>(
    ZxFrameProcessor<R> Function() create, {
    double? maxRate,
  }) => throw UnimplementedError();

  /// Copies of the frames, converted in native code as [ZxFrame.convert] does,
  /// for this isolate.
  ///
  /// Simple, but a full HD color image is 8 MB: ask for what you need. Frames
  /// are skipped while the isolate is busy. A single-subscription stream:
  /// nothing is done before it is listened to, and while it is paused.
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
  }) => throw UnimplementedError();
}
