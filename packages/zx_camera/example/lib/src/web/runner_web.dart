// The work on the frames on the web: the pixel work in Dart, on the main
// thread for both plugins, where all of the app's Dart runs. zx_camera's
// processor gets the frame in YUV as the browser gives it; the camera plugin
// gives RGBA, whose gray is taken first, as natively its frame is copied.
import 'dart:typed_data';

import 'package:camera/camera.dart' as plugin;
import 'package:zx_camera/zx_camera.dart';

import '../vision/models.dart';
import '../vision/seen.dart';
import '../works.dart';
import 'dart_works.dart';
import 'system_web.dart';

/// The last result of [work], on either side; null before the first.
double? lastResult(Work work) => DartWorks.last(work);

ZxPixelFormat? _format;

/// How zx_camera's frames are laid out here: as the browser gives them.
String zxFrameFormat() => switch (_format) {
  null => '',
  ZxPixelFormat.nv12 => 'NV12',
  ZxPixelFormat.i420 => 'I420',
  final format => format.name.toUpperCase(),
};

/// [work] on the frames of [camera], in a Dart processor on the main thread.
ZxFrameTask<Object> addWork(ZxCamera camera, Work work, Models models) {
  if (!work.inC) {
    throw UnsupportedError('${work.label} needs OpenCV: not on the web yet.');
  }
  return camera.addProcessor<Object>(() => _WorkProcessor(work));
}

final class _WorkProcessor extends ZxFrameProcessor<Object> {
  _WorkProcessor(this.work);

  final Work work;
  final DartWorks _works = DartWorks();

  @override
  Object? process(ZxFrame frame) {
    final watch = Stopwatch()..start();
    try {
      _format = frame.format;
      if (work != Work.frames) _run(frame);
      return null;
    } finally {
      MainThread.add(watch.elapsedMicroseconds);
    }
  }

  void _run(ZxFrame frame) {
    final planes = frame.planes;
    final y = planes[0];
    switch (frame.format) {
      case ZxPixelFormat.rgba || ZxPixelFormat.bgra:
        _works.runPacked(
          work,
          y.bytes,
          frame.width,
          frame.height,
          y.bytesPerRow,
          bgra: frame.format == ZxPixelFormat.bgra,
        );
      case ZxPixelFormat.nv12 || ZxPixelFormat.nv21:
        final uv = planes[1].bytes;
        final second = Uint8List.sublistView(uv, 1);
        final nv12 = frame.format == ZxPixelFormat.nv12;
        _works.run(
          work,
          YuvPicture(
            y: y.bytes,
            width: frame.width,
            height: frame.height,
            yStride: y.bytesPerRow,
            u: nv12 ? uv : second,
            v: nv12 ? second : uv,
            uvStride: planes[1].bytesPerRow,
            uvStep: 2,
          ),
        );
      case _ when planes.length >= 3:
        _works.run(
          work,
          YuvPicture(
            y: y.bytes,
            width: frame.width,
            height: frame.height,
            yStride: y.bytesPerRow,
            u: planes[1].bytes,
            v: planes[2].bytes,
            uvStride: planes[1].bytesPerRow,
            uvStep: planes[1].bytesPerPixel,
          ),
        );
      case _:
        _works.run(
          work,
          YuvPicture(
            y: y.bytes,
            width: frame.width,
            height: frame.height,
            yStride: y.bytesPerRow,
          ),
        );
    }
  }
}

/// The work on the camera plugin's frames: RGBA in Dart bytes, on the main
/// thread.
class PluginWork {
  /// Prepares [work].
  PluginWork(this.work, Models models) {
    if (!work.inC) {
      throw UnsupportedError('${work.label} needs OpenCV: not on the web yet.');
    }
  }

  /// What is done with every frame.
  final Work work;

  final DartWorks _works = DartWorks();

  /// The last number of a frame.
  double? result;

  /// What a real task found: none on the web.
  Seen? seen;

  /// Does the work on [image]; how long taking its gray (the stand-in for the
  /// native copy) and the work took, in microseconds.
  (int, int) run(
    plugin.CameraImage image,
    ZxFrameGeometry Function() geometry,
  ) {
    final watch = Stopwatch()..start();
    final plane = image.planes.first;
    final int prepared;
    if (work == Work.rgba) {
      prepared = 0;
      result = _works.runPacked(
        work,
        plane.bytes,
        image.width,
        image.height,
        plane.bytesPerRow,
      );
    } else {
      final gray = _works.grayOf(
        plane.bytes,
        image.width,
        image.height,
        plane.bytesPerRow,
      );
      prepared = watch.elapsedMicroseconds;
      result = _works.run(work, gray);
    }
    final total = watch.elapsedMicroseconds;
    MainThread.add(total);
    return (prepared, total - prepared);
  }

  /// Nothing to tell on the web.
  void receive(Object? message) {}

  /// Nothing to free.
  void dispose() {}
}
