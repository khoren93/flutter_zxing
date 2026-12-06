// One camera plugin with one work on its frames: a lane. The comparison opens
// one lane at a time, with the same settings for both plugins: those chosen on
// Devices on the Camera tab, and the back camera, 1080p and 30 frames a second
// in diagnostics. Frames are YUV 4:2:0.
import 'dart:async';
import 'dart:ffi';
import 'dart:io';

import 'package:camera/camera.dart' as plugin;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show DeviceOrientation;
import 'package:material_ui/material_ui.dart';
import 'package:zx_camera/ffi.dart';
import 'package:zx_camera/zx_camera.dart';

import 'canny.dart';
import 'look.dart';
import 'vision/models.dart';
import 'vision/overlay.dart';
import 'vision/picture.dart';
import 'vision/seen.dart';
import 'vision/vision.dart';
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

  /// A lane of this plugin with [work], its camera opened with [config].
  Lane lane(Work work, [ZxCameraConfig config = const ZxCameraConfig()]) =>
      switch (this) {
        zx => ZxLane(work, config),
        plugin => PluginLane(work, config),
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
  Lane(this.work, this.config);

  /// What is done with every frame.
  final Work work;

  /// The camera, its resolution and frame rate: the camera plugin takes the
  /// closest of its presets.
  final ZxCameraConfig config;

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

  /// Why its camera pauses, while it does: only zx_camera tells.
  ValueListenable<ZxCameraInterruption?> get interruption => _never;
  static final ValueNotifier<ZxCameraInterruption?> _never = ValueNotifier(
    null,
  );

  /// What a real task found in the last frame it finished.
  ValueListenable<Seen?> get seen => _seen;
  final ValueNotifier<Seen?> _seen = ValueNotifier(null);

  /// The color the color task looks for.
  Hue get hue => _hue;
  Hue _hue = Hue.red;

  /// Looks for [hue] from the next frame on.
  void chooseHue(Hue hue) {
    _hue = hue;
    _tellHue(hue);
  }

  void _tellHue(Hue hue);

  /// [seen] over the picture of [layout].
  Widget _overlay(ZxPreviewLayout layout) =>
      SeenOverlay(seen: seen, layout: layout, color: side.color);
}

/// zx_camera: the work in a native processor on the frame where it is, or
/// OpenCV in a Dart processor over the frame's pixels.
class ZxLane extends Lane {
  ZxLane(super.work, super.config);

  late final ZxCamera camera = ZxCamera(config);
  ZxFrameTask<Object>? _task;
  final ValueNotifier<Object?> _error = ValueNotifier(null);
  final ValueNotifier<ZxCameraInterruption?> _interruption = ValueNotifier(
    null,
  );
  double? _opencvResult;

  @override
  Side get side => Side.zx;

  @override
  Future<void> open() async {
    camera.addListener(_watch);
    if (work.takesFrames) {
      final ZxFrameTask<Object> task;
      if (work.isReal) {
        final Models models;
        try {
          models = await Models.of(work);
        } catch (error) {
          _error.value = error;
          rethrow;
        }
        task = camera.addProcessor<Object>(_VisionProcessor.of(work, models));
      } else {
        task = work.inC
            ? camera.addNativeProcessor<Object>(
                worksProcessor(work.code),
                decode: (_) => null,
              )
            : camera.addProcessor<Object>(_CannyProcessor.new);
      }
      task.results.listen((result) {
        if (result is double) _opencvResult = result;
        if (result is Seen) _seen.value = result;
      }, onError: (Object error) => _error.value = error);
      _task = task;
    }
    await camera.open();
  }

  void _watch() {
    final state = camera.value;
    _interruption.value = state.status == ZxCameraStatus.interrupted
        ? state.interruption
        : null;
    if (state.error case final error?) {
      _error.value = error;
    } else if (_error.value is ZxCameraException) {
      // The camera came back by itself, as when the user allowed it.
      _error.value = null;
    }
  }

  @override
  Future<void> close() async {
    camera.removeListener(_watch);
    await _task?.cancel();
    await camera.close();
    camera.dispose();
  }

  @override
  void _tellHue(Hue hue) {
    if (work == Work.color) _task?.send(hue.name);
  }

  @override
  Widget preview(BuildContext context) => ZxCameraPreview(
    camera,
    overlayBuilder: work.isReal ? (context, layout) => _overlay(layout) : null,
  );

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

  @override
  ValueListenable<ZxCameraInterruption?> get interruption => _interruption;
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

/// The camera plugin: frames come to the main isolate as Dart bytes. Work in
/// C needs them in native memory first; OpenCV too.
class PluginLane extends Lane {
  PluginLane(super.work, super.config);

  /// The controller once it is initialized: the preview waits for it.
  final ValueNotifier<plugin.CameraController?> _controller = ValueNotifier(
    null,
  );
  final CopyingWorker _worker = CopyingWorker();
  Canny? _canny;
  Vision? _vision;
  plugin.CameraDescription? _description;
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
      final models = work.isReal ? await Models.of(work) : Models.none;
      final description = await _choose(config.selector);
      _description = description;
      final controller = plugin.CameraController(
        description,
        _preset(config.resolution),
        enableAudio: false,
        fps: config.frameRate.max.round(),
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
        if (work.isReal) {
          _vision = Vision.create(work, models)..receive(hue.name);
        }
        await controller.startImageStream(_frame);
      }
    } catch (error) {
      _error.value = error;
      rethrow;
    }
  }

  /// The camera of [selector]: both plugins name a camera by the platform's
  /// identifier.
  static Future<plugin.CameraDescription> _choose(
    ZxCameraSelector selector,
  ) async {
    final cameras = await plugin.availableCameras();
    if (cameras.isEmpty) {
      throw const ZxCameraException(ZxCameraErrorCode.notFound, 'No camera');
    }
    var facing = selector.facing;
    if (selector.id case final id?) {
      for (final camera in cameras) {
        if (camera.name == id) {
          return camera;
        }
      }
      final devices = await ZxCamera.devices();
      facing = devices.where((d) => d.id == id).firstOrNull?.facing;
    }
    final direction = switch (facing) {
      ZxCameraFacing.front => plugin.CameraLensDirection.front,
      ZxCameraFacing.external => plugin.CameraLensDirection.external,
      _ => plugin.CameraLensDirection.back,
    };
    return cameras.firstWhere(
      (c) => c.lensDirection == direction,
      orElse: () => cameras.first,
    );
  }

  /// The camera plugin's preset nearest to [resolution].
  static plugin.ResolutionPreset _preset(ZxCameraResolution resolution) =>
      switch (resolution.height) {
        <= 480 => plugin.ResolutionPreset.medium,
        <= 720 => plugin.ResolutionPreset.high,
        <= 1080 => plugin.ResolutionPreset.veryHigh,
        _ => plugin.ResolutionPreset.ultraHigh,
      };

  /// How [image] stands on the screen. iOS turns the frames to the device's
  /// orientation itself, and mirrors those of a front camera as the preview;
  /// Android gives them as the sensor does, and mirrors only the preview.
  ZxFrameGeometry _geometry(plugin.CameraImage image) {
    final description = _description;
    if (Platform.isIOS || description == null) {
      return ZxFrameGeometry(width: image.width, height: image.height);
    }
    final front = description.lensDirection == plugin.CameraLensDirection.front;
    final turned = switch (_controller.value?.value.deviceOrientation) {
      DeviceOrientation.landscapeLeft => 90,
      DeviceOrientation.portraitDown => 180,
      DeviceOrientation.landscapeRight => 270,
      _ => 0,
    };
    final sensor = description.sensorOrientation;
    return ZxFrameGeometry(
      width: image.width,
      height: image.height,
      rotation: front ? (sensor + turned) % 360 : (sensor - turned + 360) % 360,
      mirrored: front,
    );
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
        _seen.value = vision.run(
          Picture(
            y: y,
            u: u,
            v: v,
            width: image.width,
            height: image.height,
            yStride: planes[0].bytesPerRow,
            uvStride: color ? planes[1].bytesPerRow : 0,
            uvStep: uvStep,
            geometry: _geometry(image),
          ),
        );
      } else if (work.inC) {
        _result = _worker.run(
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
    _vision?.dispose();
  }

  @override
  void _tellHue(Hue hue) => _vision?.receive(hue.name);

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
              final picture = portrait ? size.flipped : size;
              final preview = ClipRect(
                child: SizedBox.expand(
                  child: FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(
                      width: picture.width,
                      height: picture.height,
                      child: plugin.CameraPreview(controller),
                    ),
                  ),
                ),
              );
              if (!work.isReal) return preview;
              return Stack(
                fit: StackFit.expand,
                children: [
                  preview,
                  LayoutBuilder(
                    builder: (context, constraints) => _overlay(
                      ZxPreviewLayout(
                        pictureSize: picture,
                        viewSize: constraints.biggest,
                      ),
                    ),
                  ),
                ],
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
