import 'dart:async';
import 'dart:collection';
import 'dart:ui' show Rect;

import '../camera/camera_exception.dart';
import '../core/core.dart';
import '../frames/frame_processor.dart';
import '../frames/frame_task.dart';
import '../frames/image.dart';
import 'frame_web.dart';

/// A frame that a task holds until it is done with it.
abstract interface class HeldFrame {
  /// When it was captured, on the clock of `coreNow`.
  Duration get time;

  /// Its number.
  int get sequence;

  /// The task is done with it.
  void release();
}

/// The pixels of a camera frame that tasks share: back to the pool when the
/// last one is done with them.
final class SharedFrame implements HeldFrame {
  /// Creates frame [sequence], captured at [time], held by [holders] tasks.
  SharedFrame(this.make, this.time, this.sequence, this.holders, this._release);

  /// A frame of its own for a task, over the shared pixels.
  final WebFrame Function() make;

  @override
  final Duration time;

  @override
  final int sequence;

  /// How many tasks still hold it.
  int holders;

  final void Function() _release;

  @override
  void release() {
    if (--holders == 0) {
      _release();
    }
  }
}

/// What the core asks of a task of the web.
abstract interface class WebTaskHub {
  /// The time between two frames of the camera now, 0 if unknown.
  Duration get frameGap;

  /// A task began, ended, or was turned on or off.
  void tasksChanged();

  /// The task has ended.
  void removeTask(WebTask<Object, HeldFrame> task);
}

/// A task that the core of the web hands frames of the kind [F].
abstract base class WebTask<R extends Object, F extends HeldFrame>
    extends ZxFrameTask<R> {
  /// Creates a task of [hub].
  WebTask(this.hub, this._maxRate) : super.base() {
    _setInterval();
  }

  /// The core.
  final WebTaskHub hub;

  final Completer<void> _started = Completer();
  final Completer<void> _done = Completer();
  final StreamController<R> _results = StreamController.broadcast(sync: true);

  bool _enabled = true;
  double? _maxRate;

  /// Whether [cancel] was called.
  bool cancelled = false;

  /// The frame in work, and the one waiting for it.
  F? _working;
  F? _waiting;

  /// The number of the first frame whose results count.
  int _since = 0;

  /// See `zxc_task.c`: when the next frame is due, and how far apart.
  Duration _due = Duration.zero;
  Duration _interval = Duration.zero;

  // Stats.
  int _processed = 0;
  int _skipped = 0;
  int _failed = 0;
  final Queue<(Duration, Duration, Duration)> _recent = Queue();

  /// The highest sequence number of the frames seen so far.
  int lastSequence = -1;

  @override
  Stream<R> get results => _results.stream;

  @override
  bool get enabled => _enabled;

  @override
  set enabled(bool value) {
    if (value == _enabled) {
      return;
    }
    _enabled = value;
    if (!value) {
      _drop();
    }
    _since = lastSequence + 1;
    hub.tasksChanged();
  }

  @override
  double? get maxRate => _maxRate;

  @override
  set maxRate(double? value) {
    checkRate(value);
    final before = _interval;
    _maxRate = value;
    _setInterval();
    if (_due != Duration.zero) {
      _due += _interval - before;
    }
  }

  void _setInterval() {
    final rate = _maxRate;
    _interval = rate == null
        ? Duration.zero
        : Duration(microseconds: (1e6 / rate).round());
  }

  @override
  ZxTaskStats get stats {
    final now = coreNow();
    while (_recent.isNotEmpty &&
        now - _recent.first.$1 > const Duration(seconds: 1)) {
      _recent.removeFirst();
    }
    var processing = Duration.zero;
    var latency = Duration.zero;
    for (final (_, work, late) in _recent) {
      processing += work;
      latency += late;
    }
    final count = _recent.length;
    return ZxTaskStats(
      processed: _processed,
      skipped: _skipped,
      failed: _failed,
      processingTime: count == 0 ? Duration.zero : processing ~/ count,
      latency: count == 0 ? Duration.zero : latency ~/ count,
    );
  }

  @override
  Future<void> get started => _started.future;

  @override
  Future<void> get done => _done.future;

  /// Whether the task gets frames now.
  bool get isOpen => _enabled && !cancelled && _started.isCompleted;

  /// Whether the task takes the frame of [time]: the frame nearest to when one
  /// is due, as `zxc_task.c` chooses.
  bool takes(Duration time) {
    if (!isOpen) {
      return false;
    }
    if (_interval == Duration.zero) {
      return true;
    }
    if (_due - time > hub.frameGap ~/ 2) {
      return false;
    }
    final missed = time - _due > _interval ~/ 2;
    _due = (missed ? time : _due) + _interval;
    return true;
  }

  /// A frame for the task, which [takes] it.
  void offer(F frame) {
    if (_working == null) {
      _work(frame);
    } else {
      if (_waiting case final old?) {
        _skipped++;
        old.release();
      }
      _waiting = frame;
    }
  }

  void _drop() {
    _waiting?.release();
    _waiting = null;
  }

  Future<void> _work(F held) async {
    _working = held;
    lastSequence = held.sequence > lastSequence ? held.sequence : lastSequence;
    final began = coreNow();
    Duration? took;
    try {
      took = await work(held, held.sequence >= _since);
    } finally {
      final ended = coreNow();
      _processed++;
      _recent.add((ended, took ?? ended - began, ended - held.time));
      _working = null;
      held.release();
    }
    await afterFrame();
    final next = _waiting;
    _waiting = null;
    if (next != null) {
      if (isOpen) {
        unawaited(_work(next));
      } else {
        next.release();
      }
    } else if (cancelled) {
      unawaited(_finish());
    }
  }

  /// Does the work on a frame; [counts] if its results are wanted. Returns
  /// the time it took if it knows better than the time until it returns.
  Future<Duration?> work(F frame, bool counts);

  /// Between two frames: messages.
  Future<void> afterFrame() async {}

  /// A frame failed.
  void countFailure() => _failed++;

  @override
  Future<void> cancel() {
    if (!cancelled) {
      cancelled = true;
      _drop();
      hub.tasksChanged();
      if (_working == null) {
        unawaited(_finish());
      }
    }
    return _done.future.then((_) {}, onError: (_) {});
  }

  bool _finishing = false;

  Future<void> _finish() async {
    if (_finishing) {
      return;
    }
    _finishing = true;
    try {
      await stop();
      end();
    } on Object catch (error, stackTrace) {
      end(error, stackTrace);
    }
  }

  /// Called once when the task ends after [cancel].
  Future<void> stop() async {}

  /// The processor gets frames.
  void start() {
    if (!_started.isCompleted) {
      _started.complete();
      hub.tasksChanged();
    }
  }

  /// Emits a result.
  void emit(R result) {
    if (!_results.isClosed) {
      _results.add(result);
    }
  }

  /// Emits an error.
  void emitError(Object error, [StackTrace? stackTrace]) {
    if (!_results.isClosed) {
      _results.addError(error, stackTrace);
    }
  }

  /// The task has ended.
  void end([Object? error, StackTrace? stackTrace]) {
    if (_done.isCompleted) {
      return;
    }
    cancelled = true;
    _drop();
    if (!_started.isCompleted) {
      _started.complete();
    }
    hub.removeTask(this);
    unawaited(_results.close());
    if (error == null) {
      _done.complete();
    } else {
      _done.completeError(error, stackTrace);
    }
  }
}

/// A task over the pixels that the core copied.
abstract base class PixelTask<R extends Object>
    extends WebTask<R, SharedFrame> {
  /// Creates a task of [hub].
  PixelTask(super.hub, super.maxRate);

  @override
  Future<Duration?> work(SharedFrame shared, bool counts) async {
    final frame = shared.make();
    try {
      await process(frame, counts);
    } finally {
      frame.end();
    }
    return null;
  }

  /// Processes a frame; [counts] if its results are wanted.
  Future<void> process(WebFrame frame, bool counts);
}

/// A processor in Dart, on the main isolate: the web has no other that could
/// read the frames.
final class DartTask<R extends Object> extends PixelTask<R> {
  /// Creates the processor and starts it.
  DartTask(super.hub, ZxFrameProcessor<R> Function() create, super.maxRate) {
    unawaited(_start(create));
  }

  /// See `IsolateTask`.
  static const _patience = Duration(seconds: 5);

  ZxFrameProcessor<R>? _processor;
  final List<Object?> _messages = [];
  bool _delivering = false;

  Future<void> _start(ZxFrameProcessor<R> Function() create) async {
    try {
      final processor = _processor = create();
      await processor.start();
    } on Object catch (error, stackTrace) {
      end(error, stackTrace);
      return;
    }
    if (cancelled) {
      await _finish();
      return;
    }
    start();
    await afterFrame();
  }

  @override
  Future<void> process(WebFrame frame, bool counts) async {
    try {
      final result = await _processor!.process(frame);
      if (result != null && counts && enabled) {
        emit(result);
      }
    } on Object catch (error, stackTrace) {
      countFailure();
      if (counts && enabled) {
        emitError(error, stackTrace);
      }
    }
  }

  @override
  void send(Object? message) {
    if (cancelled) {
      return;
    }
    _messages.add(message);
    if (_started.isCompleted && _working == null) {
      unawaited(afterFrame());
    }
  }

  @override
  Future<void> afterFrame() async {
    if (_delivering) {
      return;
    }
    _delivering = true;
    try {
      while (_messages.isNotEmpty && _processor != null) {
        final message = _messages.removeAt(0);
        try {
          _processor!.receive(message);
        } on Object catch (error, stackTrace) {
          emitError(error, stackTrace);
        }
      }
    } finally {
      _delivering = false;
    }
  }

  @override
  Future<void> stop() async {
    final processor = _processor;
    if (processor == null) {
      return;
    }
    // One that does not stop in time is left alone.
    await Future.any([
      Future.sync(processor.stop),
      Future<void>.delayed(_patience),
    ]);
  }
}

/// The images of `ZxCamera.images`.
final class ImageTask extends PixelTask<ZxImage> {
  /// Creates a task that makes the images of a request.
  ImageTask(super.hub, this._request, super.maxRate) {
    start();
  }

  /// See the native `ImageTask`.
  static const _patience = Duration(seconds: 1);

  final ImageRequest _request;
  bool _held = false;
  Timer? _away;

  /// The listener paused: images wait, and stop after a while.
  void hold() {
    if (_held || cancelled) {
      return;
    }
    _held = true;
    _away = Timer(_patience, () => enabled = false);
  }

  /// The listener goes on.
  void resume() {
    if (!_held) {
      return;
    }
    _held = false;
    _away?.cancel();
    _away = null;
    enabled = true;
  }

  @override
  bool takes(Duration time) => !_held && super.takes(time);

  @override
  Future<void> process(WebFrame frame, bool counts) async {
    try {
      final geometry = frame.geometry;
      final pixels = geometry.rectFromPicture(_request.crop);
      final part =
          frame.crop(_clip(pixels, geometry.width, geometry.height))
              as WebFrame;
      final image = convertFrame(
        part,
        ImageRequest(
          format: _request.format,
          crop: ImageRequest.wholePicture,
          width: _request.width,
          height: _request.height,
          upright: _request.upright,
        ),
        part.geometry,
      );
      if (counts && enabled) {
        emit(image);
      }
    } on Object catch (error) {
      countFailure();
      if (counts && enabled) {
        emitError(ZxCameraException(ZxCameraErrorCode.failed, '$error'));
      }
    }
  }

  static Rect _clip(Rect pixels, int width, int height) => pixels.intersect(
    Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
  );

  @override
  void end([Object? error, StackTrace? stackTrace]) {
    _away?.cancel();
    _away = null;
    super.end(error, stackTrace);
  }

  @override
  void send(Object? message) =>
      throw UnsupportedError('The task takes no messages.');
}
