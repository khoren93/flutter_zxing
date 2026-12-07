// The work on the frames natively: works.c and OpenCV. zx_camera runs it on
// the frame where it is; the camera plugin's frames are copied to native
// memory first.
import 'dart:ffi';
import 'dart:io';

import 'package:camera/camera.dart' as plugin;
import 'package:zx_camera/ffi.dart';
import 'package:zx_camera/zx_camera.dart';

import '../canny.dart';
import '../vision/models.dart';
import '../vision/picture.dart';
import '../vision/seen.dart';
import '../vision/vision.dart';
import '../works.dart';
import 'works_native.dart';

export 'works_native.dart' show lastResult;

/// How zx_camera's frames are laid out here.
String zxFrameFormat() => Platform.isAndroid ? 'NV21' : 'NV12';

/// [work] on the frames of [camera]: works.c in a native processor on the
/// frame where it is, or OpenCV in a Dart processor over the frame's pixels.
/// Its results: a number now and then, or what a real task found.
ZxFrameTask<Object> addWork(ZxCamera camera, Work work, Models models) =>
    work.isReal
    ? camera.addProcessor<Object>(_VisionProcessor.of(work, models))
    : work.inC
    ? camera.addNativeProcessor<Object>(
        worksProcessor(work.code),
        decode: (_) => null,
      )
    : camera.addProcessor<Object>(_CannyProcessor.new);

/// OpenCV in zx_camera's isolate, over the frame where it is.
final class _CannyProcessor extends ZxFrameProcessor<Object> {
  final Canny _canny = Canny();
  int _frames = 0;

  @override
  Object? process(ZxFrame frame) {
    final y = frame.planes.first;
    final result = _canny.run(y.pointer, y.width, y.height, y.bytesPerRow);
    // The app shows it once a second: one message, not one a frame.
    return _frames++ % 30 == 0 ? result : null;
  }

  @override
  void stop() => _canny.dispose();
}

/// A real task in zx_camera's isolate, over the frame where it is.
final class _VisionProcessor extends ZxFrameProcessor<Object> {
  _VisionProcessor(this.work, this.models);

  /// Makes one in the isolate. Static: a closure made in a method would take
  /// its `this` along, and a camera cannot go to another isolate.
  static _VisionProcessor Function() of(Work work, Models models) =>
      () => _VisionProcessor(work, models);

  final Work work;
  final Models models;
  Vision? _vision;

  @override
  void start() => _vision = Vision.create(work, models);

  @override
  Object? process(ZxFrame frame) {
    final planes = frame.planes;
    // YUV from the camera; gray alone from the fake cameras of the tests.
    final color = planes.length == 3;
    return _vision!.run(
      Picture(
        y: planes[0].pointer,
        u: color ? planes[1].pointer : null,
        v: color ? planes[2].pointer : null,
        width: frame.width,
        height: frame.height,
        yStride: planes[0].bytesPerRow,
        uvStride: color ? planes[1].bytesPerRow : 0,
        uvStep: color ? planes[1].bytesPerPixel : 0,
        geometry: frame.geometry,
      ),
    );
  }

  @override
  void receive(Object? message) => _vision?.receive(message);

  @override
  void stop() => _vision?.dispose();
}

/// The work on the camera plugin's frames, which come to the main isolate as
/// Dart bytes: work in C needs them in native memory first; OpenCV too.
class PluginWork {
  /// Prepares [work], with the networks of a real task in [models].
  PluginWork(this.work, Models models)
    : _canny = work == Work.opencv ? Canny() : null,
      _vision = work.isReal ? Vision.create(work, models) : null;

  /// What is done with every frame.
  final Work work;

  final CopyingWorker _worker = CopyingWorker();
  final Canny? _canny;
  final Vision? _vision;

  /// The last number of a frame.
  double? result;

  /// What a real task found in the last frame.
  Seen? seen;

  /// Does the work on [image], which stands as [geometry] says; how long the
  /// copy and the work took, in microseconds.
  (int, int) run(
    plugin.CameraImage image,
    ZxFrameGeometry Function() geometry,
  ) {
    final watch = Stopwatch()..start();
    final planes = image.planes;
    final y = _worker.copy(0, planes[0].bytes);
    final color = work.needsColor && planes.length >= 2;
    final u = color ? _worker.copy(1, planes[1].bytes) : null;
    // Android: U and V; iOS: one plane, U and V in turn.
    final v = !color
        ? null
        : planes.length >= 3
        ? _worker.copy(2, planes[2].bytes)
        : Pointer<Uint8>.fromAddress(u!.address + 1);
    final copied = watch.elapsedMicroseconds;
    final uvStep = !color
        ? 0
        : planes.length >= 3
        ? planes[1].bytesPerPixel ?? 1
        : 2;
    if (_vision case final vision?) {
      seen = vision.run(
        Picture(
          y: y,
          u: u,
          v: v,
          width: image.width,
          height: image.height,
          yStride: planes[0].bytesPerRow,
          uvStride: color ? planes[1].bytesPerRow : 0,
          uvStep: uvStep,
          geometry: geometry(),
        ),
      );
    } else if (work.inC) {
      result = _worker.run(
        work,
        y: y,
        u: u,
        v: v,
        width: image.width,
        height: image.height,
        yStride: planes[0].bytesPerRow,
        uvStride: color ? planes[1].bytesPerRow : 0,
        uvStep: uvStep,
      );
    } else {
      result = _canny?.run(y, image.width, image.height, planes[0].bytesPerRow);
    }
    return (copied, watch.elapsedMicroseconds - copied);
  }

  /// A message for a real task: the color to find.
  void receive(Object? message) => _vision?.receive(message);

  /// Frees the native memory.
  void dispose() {
    _worker.dispose();
    _canny?.dispose();
    _vision?.dispose();
  }
}
