// One camera plugin with one work on its frames: a lane. The comparison opens
// one lane at a time, with the same settings for both plugins: the back
// camera, 1080p, 30 frames a second, YUV 4:2:0.
import 'dart:async';
import 'dart:ffi';
import 'dart:io';

import 'package:camera/camera.dart' as plugin;
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zx_camera/ffi.dart';
import 'package:zx_camera/zx_camera.dart';

import 'canny.dart';
import 'look.dart';
import 'works.dart';

/// A camera plugin.
enum Side {
  zx('zx_camera', Look.zx),
  plugin('camera', Look.plugin);

  const Side(this.label, this.color);

  /// Its package name.
  final String label;

  /// Its color in the example.
  final Color color;

  /// The plugins this platform can compare: `camera` has frames only on
  /// Android and iOS.
  static List<Side> get available => [
    zx,
    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) plugin,
  ];

  /// A lane of this plugin with [work].
  Lane lane(Work work) => switch (this) {
    zx => ZxLane(work),
    plugin => PluginLane(work),
  };
}

/// What a lane's camera gives.
class CameraFacts {
  /// Creates the facts.
  const CameraFacts({
    required this.width,
    required this.height,
    required this.format,
  });

  /// The size of a frame, as the sensor gives it.
  final int width;
  final int height;

  /// How its pixels are laid out.
  final String format;

  /// As JSON.
  Map<String, Object?> toJson() => {
    'width': width,
    'height': height,
    'format': format,
  };

  /// From JSON.
  static CameraFacts? fromJson(Object? json) => json is Map<String, Object?>
      ? CameraFacts(
          width: json['width']! as int,
          height: json['height']! as int,
          format: json['format']! as String,
        )
      : null;

  @override
  String toString() => '$width×$height $format';
}

/// One plugin, open, with one work on its frames.
abstract class Lane {
  Lane(this.work);

  /// What is done with every frame.
  final Work work;

  /// The plugin.
  Side get side;

  /// Opens the camera and starts the work.
  Future<void> open();

  /// Stops the work and closes the camera.
  Future<void> close();

  /// The picture.
  Widget preview(BuildContext context);

  /// Frames the work has finished so far.
  int get done;

  /// Time the work takes on a frame, by the work's own clock: averaged over
  /// the last second.
  Duration get workTime;

  /// Time spent copying a frame to native memory: only the camera plugin.
  Duration get copyTime => Duration.zero;

  /// The camera's frames, once it has given one.
  CameraFacts? get facts;

  /// The work's last number of a frame, at least once a second; null before
  /// the first.
  double? get result;

  /// Why the lane failed, if it did.
  ValueListenable<Object?> get error;
}

/// zx_camera: the work in a native processor on the frame where it is, or
/// OpenCV in a Dart processor over the frame's pixels.
class ZxLane extends Lane {
  ZxLane(super.work);

  final ZxCamera camera = ZxCamera(
    const ZxCameraConfig(
      resolution: ZxCameraResolution.fullHd,
      frameRate: ZxFrameRate(30),
    ),
  );
  ZxFrameTask<Object>? _task;
  final ValueNotifier<Object?> _error = ValueNotifier(null);
  double? _opencvResult;

  @override
  Side get side => Side.zx;

  @override
  Future<void> open() async {
    camera.addListener(_watch);
    if (work.takesFrames) {
      final task = work.inC
          ? camera.addNativeProcessor<Object>(
              worksProcessor(work.code),
              decode: (_) => null,
            )
          : camera.addProcessor<Object>(_CannyProcessor.new);
      task.results.listen((result) {
        if (result is double) _opencvResult = result;
      }, onError: (Object error) => _error.value = error);
      _task = task;
    }
    await camera.open();
  }

  void _watch() {
    if (camera.value.error case final error?) _error.value = error;
  }

  @override
  Future<void> close() async {
    camera.removeListener(_watch);
    await _task?.cancel();
    await camera.close();
    camera.dispose();
  }

  @override
  Widget preview(BuildContext context) => ZxCameraPreview(camera);

  @override
  int get done => _task?.stats.processed ?? 0;

  @override
  double? get result => !work.hasResult
      ? null
      : work.inC
      ? lastResult(work)
      : _opencvResult;

  @override
  Duration get workTime => _task?.stats.processingTime ?? Duration.zero;

  @override
  CameraFacts? get facts => switch (camera.value.geometry) {
    null => null,
    final geometry => CameraFacts(
      width: geometry.width,
      height: geometry.height,
      format: Platform.isAndroid ? 'NV21' : 'NV12',
    ),
  };

  @override
  ValueListenable<Object?> get error => _error;
}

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

/// The camera plugin: frames come to the main isolate as Dart bytes. Work in
/// C needs them in native memory first; OpenCV too.
class PluginLane extends Lane {
  PluginLane(super.work);

  /// The controller once it is initialized: the preview waits for it.
  final ValueNotifier<plugin.CameraController?> _controller = ValueNotifier(
    null,
  );
  final CopyingWorker _worker = CopyingWorker();
  Canny? _canny;
  bool _closed = false;
  int _done = 0;
  double? _result;
  CameraFacts? _facts;
  final ValueNotifier<Object?> _error = ValueNotifier(null);
  final _Average _work = _Average();
  final _Average _copy = _Average();

  @override
  Side get side => Side.plugin;

  @override
  Future<void> open() async {
    try {
      final cameras = await plugin.availableCameras();
      final back = cameras.firstWhere(
        (c) => c.lensDirection == plugin.CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = plugin.CameraController(
        back,
        plugin.ResolutionPreset.veryHigh,
        enableAudio: false,
        fps: 30,
        imageFormatGroup: plugin.ImageFormatGroup.yuv420,
      );
      await controller.initialize();
      if (_closed) {
        await controller.dispose();
        return;
      }
      _controller.value = controller;
      if (work.takesFrames) {
        if (work == Work.opencv) _canny = Canny();
        await controller.startImageStream(_frame);
      }
    } catch (error) {
      _error.value = error;
      rethrow;
    }
  }

  void _frame(plugin.CameraImage image) {
    if (_closed) return;
    _facts ??= CameraFacts(
      width: image.width,
      height: image.height,
      format: switch (image.planes.length) {
        3 => 'YUV 4:2:0, 3 planes',
        2 => 'YUV 4:2:0, 2 planes',
        _ => '${image.format.group.name}, ${image.planes.length} planes',
      },
    );
    if (work != Work.frames) {
      final watch = Stopwatch()..start();
      final planes = image.planes;
      final y = _worker.copy(0, planes[0].bytes);
      final color = work == Work.rgba && planes.length >= 2;
      final u = color ? _worker.copy(1, planes[1].bytes) : null;
      // Android: U and V; iOS: one plane, U and V in turn.
      final v = !color
          ? null
          : planes.length >= 3
          ? _worker.copy(2, planes[2].bytes)
          : Pointer<Uint8>.fromAddress(u!.address + 1);
      final copied = watch.elapsedMicroseconds;
      if (work.inC) {
        _result = _worker.run(
          work,
          y: y,
          u: u,
          v: v,
          width: image.width,
          height: image.height,
          yStride: planes[0].bytesPerRow,
          uvStride: color ? planes[1].bytesPerRow : 0,
          uvStep: !color
              ? 0
              : planes.length >= 3
              ? planes[1].bytesPerPixel ?? 1
              : 2,
        );
      } else {
        _result = _canny?.run(
          y,
          image.width,
          image.height,
          planes[0].bytesPerRow,
        );
      }
      _copy.add(copied);
      _work.add(watch.elapsedMicroseconds - copied);
    }
    _done++;
  }

  @override
  Future<void> close() async {
    _closed = true;
    final controller = _controller.value;
    _controller.value = null;
    if (controller != null) {
      if (controller.value.isStreamingImages) {
        await controller.stopImageStream().catchError((_) {});
      }
      await controller.dispose();
    }
    _worker.dispose();
    _canny?.dispose();
  }

  @override
  Widget preview(BuildContext context) => ValueListenableBuilder(
    valueListenable: _controller,
    builder: (context, controller, _) => controller == null
        ? const SizedBox.expand()
        : ValueListenableBuilder(
            valueListenable: controller,
            builder: (context, value, _) {
              final size = value.previewSize;
              if (!value.isInitialized || size == null) {
                return const SizedBox.expand();
              }
              final portrait =
                  MediaQuery.orientationOf(context) == Orientation.portrait;
              return ClipRect(
                child: SizedBox.expand(
                  child: FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(
                      width: portrait ? size.height : size.width,
                      height: portrait ? size.width : size.height,
                      child: plugin.CameraPreview(controller),
                    ),
                  ),
                ),
              );
            },
          ),
  );

  @override
  int get done => _done;

  @override
  double? get result => _result;

  @override
  Duration get workTime => _work.last;

  @override
  Duration get copyTime => _copy.last;

  @override
  CameraFacts? get facts => _facts;

  @override
  ValueListenable<Object?> get error => _error;
}

/// An average over the last second.
class _Average {
  final Stopwatch _clock = Stopwatch()..start();
  int _sum = 0;
  int _count = 0;
  Duration last = Duration.zero;

  void add(int microseconds) {
    _sum += microseconds;
    _count++;
    if (_clock.elapsedMilliseconds >= 1000) {
      last = Duration(microseconds: _sum ~/ _count);
      _sum = 0;
      _count = 0;
      _clock.reset();
    }
  }
}
