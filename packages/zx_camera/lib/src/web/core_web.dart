import 'dart:async';
import 'dart:collection';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

import '../camera/camera_state.dart';
import '../core/core.dart';
import '../frames/frame.dart';
import '../frames/frame_geometry.dart';
import '../frames/frame_processor.dart';
import '../frames/frame_task.dart';
import '../frames/image.dart';
import '../frames/native_result.dart';
import '../frames/pixel_format.dart';
import '../frames/wasm_module.dart';
import 'frame_web.dart';
import 'sensor_turn.dart';
import 'task_web.dart';
import 'wasm_core.dart';
import 'wasm_task_web.dart';

/// The core of the web, on the main isolate: the browser copies each frame
/// that a task wants once, into memory of its own, and the tasks share it.
final class CameraCoreImpl implements CameraCore, WebTaskHub {
  /// Creates a core.
  CameraCoreImpl() {
    WasmCore.load().ignore();
  }

  /// The most frames that tasks hold at a time, waiting ones included.
  static const maxFrames = 4;

  final Set<WebTask<Object, HeldFrame>> _tasks = {};
  final ValueNotifier<bool> _wantsFrames = ValueNotifier(false);
  bool _disposed = false;

  int _sequence = 0;
  int _delivered = 0;
  int _lost = 0;
  int _held = 0;
  final Queue<Duration> _times = Queue();
  final List<JSArrayBuffer> _pool = [];

  @override
  ValueListenable<bool> get wantsFrames => _wantsFrames;

  @override
  void tasksChanged() =>
      _wantsFrames.value = _tasks.any((task) => task.isOpen) && !_disposed;

  @override
  void removeTask(WebTask<Object, HeldFrame> task) {
    _tasks.remove(task);
    tasksChanged();
  }

  @override
  Duration get frameGap {
    if (_times.length < 2) {
      return Duration.zero;
    }
    return (_times.last - _times.first) ~/ (_times.length - 1);
  }

  @override
  ZxCameraStats get stats {
    _forget(coreNow());
    return ZxCameraStats(
      delivered: _delivered,
      lost: _lost,
      held: _held,
      frameRate: _times.length < 2
          ? 0
          : (_times.length - 1) /
                ((_times.last - _times.first).inMicroseconds / 1e6),
    );
  }

  void _forget(Duration now) {
    while (_times.isNotEmpty &&
        now - _times.first > const Duration(seconds: 1)) {
      _times.removeFirst();
    }
  }

  @override
  int createSession() {
    final id = ++_lastSession;
    _sessions[id] = WebSession._(this, id);
    return id;
  }

  T _add<T extends WebTask<Object, HeldFrame>>(T task) {
    _tasks.add(task);
    if (_disposed) {
      unawaited(task.cancel());
    }
    tasksChanged();
    return task;
  }

  @override
  ZxFrameTask<R> addProcessor<R extends Object>(
    ZxFrameProcessor<R> Function() create,
    double? maxRate,
  ) => _add<DartTask<R>>(DartTask(this, create, maxRate));

  @override
  ZxFrameTask<R> addWasmProcessor<R extends Object>(
    ZxWasmModule module,
    String create,
    R? Function(ZxNativeResult result) decode,
    double? maxRate,
  ) => _add<WasmTask<R>>(WasmTask(this, module, create, decode, maxRate));

  @override
  Stream<ZxImage> images(ImageRequest request, double? maxRate) {
    ImageTask? task;
    late final StreamController<ZxImage> controller;
    controller = StreamController(
      sync: true,
      onListen: () {
        final images = task = _add(ImageTask(this, request, maxRate));
        images.results.listen(
          controller.add,
          onError: controller.addError,
          onDone: controller.close,
        );
      },
      onPause: () => task?.hold(),
      onResume: () => task?.resume(),
      onCancel: () => task?.cancel(),
    );
    return controller.stream;
  }

  @override
  void dispose() {
    _disposed = true;
    for (final task in _tasks.toList()) {
      unawaited(task.cancel());
    }
    tasksChanged();
  }

  /// A frame of the camera, which is closed here. [rotation] is for a frame
  /// that does not say its own.
  Future<void> deliver(
    web.VideoFrame video, {
    required bool mirrored,
    Duration? captured,
    int rotation = 0,
  }) async {
    final now = coreNow();
    final sequence = _sequence++;
    _delivered++;
    _times.add(now);
    _forget(now);
    // The time of the frame, where it is on the clock of the page.
    final stamp = Duration(microseconds: video.timestamp);
    final time =
        captured ??
        ((stamp - now).abs() < const Duration(seconds: 1) ? stamp : now);
    final takers = [
      for (final task in _tasks)
        if (task.takes(time)) task,
    ];
    if (takers.isEmpty || _disposed) {
      video.close();
      return;
    }
    if (_held >= maxFrames) {
      _lost++;
      video.close();
      return;
    }
    _held++;
    final meta = _meta(video, time, sequence, mirrored, rotation);
    final pixelTasks = [
      for (final task in takers)
        if (task is PixelTask) task,
    ];
    // One holder for the copy that the pixel tasks share, one for each clone.
    var holders =
        takers.length - pixelTasks.length + (pixelTasks.isEmpty ? 0 : 1);
    JSArrayBuffer? pixels;
    void release() {
      if (--holders > 0) {
        return;
      }
      _held--;
      if (pixels case final buffer? when _pool.length < maxFrames) {
        _pool.add(buffer);
      }
    }

    try {
      // Processors in WebAssembly get a clone, which their worker copies.
      for (final task in takers) {
        if (task is WasmTask) {
          final frame = WasmFrame.video(video.clone(), meta, release);
          if (task.isOpen) {
            task.offer(frame);
          } else {
            frame.release();
          }
        }
      }
      if (pixelTasks.isEmpty) {
        return;
      }
      final WebFrame Function() make;
      try {
        final (copied, maker) = await _copy(video, meta);
        pixels = copied;
        make = maker;
      } on Object {
        _lost++;
        release();
        return;
      }
      final shared = SharedFrame(
        make,
        time,
        sequence,
        pixelTasks.length,
        release,
      );
      for (final task in pixelTasks) {
        if (task.isOpen) {
          task.offer(shared);
        } else {
          shared.release();
        }
      }
    } finally {
      video.close();
    }
  }

  /// What the tasks are told of [video].
  FrameMeta _meta(
    web.VideoFrame video,
    Duration time,
    int sequence,
    bool mirrored,
    int turn,
  ) {
    final rect = video.visibleRect;
    final (rotation, flip) = _orientation(video) ?? (turn, false);
    final colorSpace = video.colorSpace;
    return FrameMeta(
      geometry: ZxFrameGeometry(
        width: rect?.width.toInt() ?? video.displayWidth,
        height: rect?.height.toInt() ?? video.displayHeight,
        rotation: rotation,
        mirrored: mirrored != flip,
      ),
      colorMatrix: switch (colorSpace.matrix) {
        'bt709' => ZxColorMatrix.bt709,
        'bt2020-ncl' => ZxColorMatrix.bt2020,
        _ => ZxColorMatrix.bt601,
      },
      fullRange: colorSpace.fullRange ?? false,
      time: time,
      sequence: sequence,
    );
  }

  /// Copies the pixels of [video], in its own format where the core knows it,
  /// otherwise in RGBA.
  Future<(JSArrayBuffer, WebFrame Function())> _copy(
    web.VideoFrame video,
    FrameMeta meta,
  ) async {
    var format = video.format ?? '';
    var pixelFormat = _pixelFormats[format];
    final converts = pixelFormat == null;
    final options = converts
        ? web.VideoFrameCopyToOptions(format: format = 'RGBA')
        : web.VideoFrameCopyToOptions();
    pixelFormat ??= ZxPixelFormat.rgba;
    final size = video.allocationSize(options);
    final pixels = _buffer(size);
    final layout = (await video.copyTo(pixels, options).toDart).toDart;
    // Safari copies in its own format whatever was asked: the frame is lost.
    if (converts && layout.length != 1) {
      throw StateError('copied as ${video.format}, not as RGBA');
    }
    final geometry = meta.geometry;
    final layouts = _layouts(
      pixelFormat,
      format,
      layout,
      geometry.width,
      geometry.height,
    );
    final kind = pixelFormat;
    return (
      pixels,
      () => WebFrame(
        source: pixels,
        format: kind,
        geometry: geometry,
        layouts: layouts,
        colorMatrix: meta.colorMatrix,
        fullRange: meta.fullRange,
        time: meta.time,
        sequence: meta.sequence,
      ),
    );
  }

  JSArrayBuffer _buffer(int size) {
    for (final (i, buffer) in _pool.indexed) {
      if (buffer.size >= size) {
        return _pool.removeAt(i);
      }
    }
    return JSArrayBuffer(size);
  }

  /// A copy of a frame, from a platform written in Dart.
  void submitCopy(ZxFrame frame) {
    final now = coreNow();
    final sequence = _sequence++;
    _delivered++;
    _times.add(now);
    _forget(now);
    final time = frame.time == Duration.zero ? now : frame.time;
    final takers = [
      for (final task in _tasks)
        if (task.takes(time)) task,
    ];
    if (takers.isEmpty || _disposed) {
      return;
    }
    if (_held >= maxFrames) {
      _lost++;
      return;
    }
    final copy = WebFrame.copied(
      format: frame.format,
      geometry: frame.geometry,
      planes: frame.planes,
      colorMatrix: frame.colorMatrix,
      fullRange: frame.fullRange,
      time: time,
      sequence: sequence,
    );
    _held++;
    final shared = SharedFrame(
      copy.renewed,
      time,
      sequence,
      takers.length,
      () => _held--,
    );
    final meta = FrameMeta(
      geometry: copy.geometry,
      colorMatrix: copy.colorMatrix,
      fullRange: copy.fullRange,
      time: time,
      sequence: sequence,
    );
    for (final task in takers) {
      switch (task) {
        case PixelTask():
          task.offer(shared);
        case WasmTask():
          task.offer(WasmFrame.shared(shared, meta));
      }
    }
  }
}

extension on JSArrayBuffer {
  @JS('byteLength')
  external int get size;
}

const _pixelFormats = {
  'NV12': ZxPixelFormat.nv12,
  'I420': ZxPixelFormat.i420,
  'I420A': ZxPixelFormat.i420,
  'RGBA': ZxPixelFormat.rgba,
  'RGBX': ZxPixelFormat.rgba,
  'BGRA': ZxPixelFormat.bgra,
  'BGRX': ZxPixelFormat.bgra,
};

List<PlaneLayout> _layouts(
  ZxPixelFormat format,
  String name,
  List<web.PlaneLayout> layout,
  int width,
  int height,
) {
  final halfWidth = (width + 1) ~/ 2;
  final halfHeight = (height + 1) ~/ 2;
  PlaneLayout plane(int i, {int step = 1, int shift = 0, bool half = true}) =>
      PlaneLayout(
        offset: layout[i].offset + shift,
        width: half ? halfWidth : width,
        height: half ? halfHeight : height,
        bytesPerRow: layout[i].stride,
        bytesPerPixel: step,
      );
  return switch (format) {
    ZxPixelFormat.nv12 => [
      plane(0, half: false),
      plane(1, step: 2),
      plane(1, step: 2, shift: 1),
    ],
    ZxPixelFormat.i420 => [plane(0, half: false), plane(1), plane(2)],
    _ => [plane(0, step: 4, half: false)],
  };
}

/// How a browser that says so turns the frames: Chrome does where the camera
/// is not upright. Null where it does not say (Safari).
(int, bool)? _orientation(web.VideoFrame video) {
  final rotation = video.getProperty<JSAny?>('rotation'.toJS);
  if (rotation == null || !rotation.isA<JSNumber>()) {
    return null;
  }
  final flip = video.getProperty<JSAny?>('flip'.toJS);
  return (
    (rotation as JSNumber).toDartInt,
    flip != null && flip.isA<JSBoolean>() && (flip as JSBoolean).toDart,
  );
}

final Map<int, WebSession> _sessions = {};
int _lastSession = 0;

/// The session of a camera of the web, by its number.
WebSession? webSession(int id) => _sessions[id];

/// Where a camera of the browser hands its frames to the core.
final class WebSession {
  WebSession._(this._core, this._id);

  final CameraCoreImpl _core;
  final int _id;

  web.MediaStreamTrack? _track;
  web.HTMLVideoElement? _video;
  bool _mirrored = false;
  bool _front = false;
  bool _wanted = true;
  bool _started = false;
  _FrameSource? _source;

  /// Frames of [track], shown by [video], come from here on. [front] is for
  /// a camera that faces the user.
  void attach(
    web.MediaStreamTrack track,
    web.HTMLVideoElement video, {
    required bool mirrored,
    bool front = false,
  }) {
    _track = track;
    _video = video;
    _mirrored = mirrored;
    _front = front;
    _update();
  }

  /// No frames of the camera any more.
  void detach() {
    _track = null;
    _video = null;
    _update();
  }

  /// Whether a task wants frames.
  set wanted(bool value) {
    _wanted = value;
    _update();
  }

  /// See `startSession`.
  void start() => _started = true;

  /// See `stopSession`.
  void stop() => _started = false;

  /// The last call.
  void end() {
    detach();
    _sessions.remove(_id);
  }

  /// See `submitCopy`.
  void submitCopy(ZxFrame frame) {
    if (_started) {
      _core.submitCopy(frame);
    }
  }

  void _update() {
    final track = _track;
    final video = _video;
    final run = track != null && video != null && _wanted && !_core._disposed;
    if (!run) {
      _source?.stop();
      _source = null;
      return;
    }
    _source ??= _FrameSource.of(track, video, (frame, captured) {
      final rotation = _rotation(frame, video);
      if (rotation == null) {
        frame.close();
        return;
      }
      _core
          .deliver(
            frame,
            mirrored: _mirrored,
            captured: captured,
            rotation: rotation,
          )
          .ignore();
    })?..start();
  }

  /// Degrees to turn [frame] where it does not say: on iOS, frames come as
  /// the sensor gives them while [video] shows them turned with the screen.
  /// Null while the video turns.
  int? _rotation(web.VideoFrame frame, web.HTMLVideoElement video) {
    if (defaultTargetPlatform != TargetPlatform.iOS ||
        _orientation(frame) != null) {
      return 0;
    }
    final rect = frame.visibleRect;
    return sensorTurn(
      front: _front,
      screenAngle: web.window.screen.orientation.angle,
      frameWidth: rect?.width.toInt() ?? frame.displayWidth,
      frameHeight: rect?.height.toInt() ?? frame.displayHeight,
      videoWidth: video.videoWidth,
      videoHeight: video.videoHeight,
    );
  }
}

/// Hands each frame of a camera to [_onFrame].
abstract base class _FrameSource {
  _FrameSource(this._onFrame);

  /// A source for the browser: frames of a track processor where it has one
  /// in the page (Chrome), otherwise those the video shows (Safari, Firefox).
  static _FrameSource? of(
    web.MediaStreamTrack track,
    web.HTMLVideoElement video,
    void Function(web.VideoFrame frame, Duration? captured) onFrame,
  ) {
    if (globalContext.has('MediaStreamTrackProcessor')) {
      return _TrackSource(track, onFrame);
    }
    if (globalContext.has('VideoFrame') &&
        video.has('requestVideoFrameCallback')) {
      return _VideoSource(video, onFrame);
    }
    return null;
  }

  final void Function(web.VideoFrame frame, Duration? captured) _onFrame;

  void start();

  void stop();
}

/// Every frame of the camera, as it comes.
final class _TrackSource extends _FrameSource {
  _TrackSource(this._track, super.onFrame);

  final web.MediaStreamTrack _track;
  web.MediaStreamTrack? _clone;
  web.ReadableStreamDefaultReader? _reader;
  bool _running = false;

  @override
  void start() {
    _running = true;
    // A clone of its own, which stops with the source.
    final clone = _clone = _track.clone();
    final processor = web.MediaStreamTrackProcessor(
      web.MediaStreamTrackProcessorInit(track: clone),
    );
    final reader = _reader =
        processor.readable.getReader() as web.ReadableStreamDefaultReader;
    unawaited(_read(reader));
  }

  Future<void> _read(web.ReadableStreamDefaultReader reader) async {
    while (_running) {
      final web.ReadableStreamReadResult result;
      try {
        result = await reader.read().toDart;
      } on Object {
        return;
      }
      if (result.done) {
        return;
      }
      final frame = result.value! as web.VideoFrame;
      if (_running) {
        _onFrame(frame, null);
      } else {
        frame.close();
      }
    }
  }

  @override
  void stop() {
    _running = false;
    _reader?.cancel().toDart.ignore();
    _reader = null;
    _clone?.stop();
    _clone = null;
  }
}

/// The frames the video shows, as it shows them.
final class _VideoSource extends _FrameSource {
  _VideoSource(this._video, super.onFrame);

  final web.HTMLVideoElement _video;
  int? _request;

  @override
  void start() => _next();

  void _next() {
    _request = _video
        .callMethod<JSNumber>(
          'requestVideoFrameCallback'.toJS,
          ((JSNumber _, JSObject metadata) {
            if (_request == null) {
              return;
            }
            _take(metadata);
            _next();
          }).toJS,
        )
        .toDartInt;
  }

  void _take(JSObject metadata) {
    final web.VideoFrame frame;
    try {
      frame = web.VideoFrame(_video);
    } on Object {
      return;
    }
    final capture = metadata.getProperty<JSAny?>('captureTime'.toJS);
    _onFrame(
      frame,
      capture != null && capture.isA<JSNumber>()
          ? Duration(
              microseconds: ((capture as JSNumber).toDartDouble * 1000).round(),
            )
          : null,
    );
  }

  @override
  void stop() {
    final request = _request;
    _request = null;
    if (request != null) {
      _video.callMethod<JSAny?>('cancelVideoFrameCallback'.toJS, request.toJS);
    }
  }
}

/// See `core.dart`.
Duration coreNow() =>
    Duration(microseconds: (web.window.performance.now() * 1000).round());

/// See `core.dart`.
int platformFunctions() => 0;

/// See `core.dart`.
void endSession(int session) => _sessions[session]?.end();

/// See `core.dart`.
void submitCopy(int session, ZxFrame frame) =>
    _sessions[session]?.submitCopy(frame);

/// See `core.dart`.
void startSession(int session) => _sessions[session]?.start();

/// See `core.dart`.
void stopSession(int session) => _sessions[session]?.stop();

/// See `core.dart`.
ZxFrame createFrame({
  required ZxPixelFormat format,
  required ZxFrameGeometry geometry,
  required List<ZxPlane> planes,
  required ZxColorMatrix colorMatrix,
  required bool fullRange,
  required Duration time,
  required int sequence,
}) => WebFrame.copied(
  format: format,
  geometry: geometry,
  planes: planes,
  colorMatrix: colorMatrix,
  fullRange: fullRange,
  time: time,
  sequence: sequence,
);
