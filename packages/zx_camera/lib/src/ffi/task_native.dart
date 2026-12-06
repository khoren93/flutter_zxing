import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:ffi/ffi.dart';

import '../camera/camera_exception.dart';
import '../core/core.dart';
import '../frames/frame_geometry.dart';
import '../frames/frame_task.dart';
import '../frames/image.dart';
import 'bindings.g.dart';
import 'core_native.dart';
import 'frame_native.dart';

/// A task of the core.
abstract base class NativeTask<R extends Object> extends ZxFrameTask<R>
    implements Finalizable {
  /// Creates a task that does nothing yet; its messages go to [port].
  NativeTask(this.core, this._maxRate, {RawReceivePort? port})
    : pointer = core.createTask(port?.sendPort.nativePort ?? 0),
      super.base() {
    _finalizer.attach(this, pointer.cast());
    zxc_task_set_max_rate(pointer, _maxRate ?? 0);
    core
      ..tasks.add(this)
      ..tasksChanged();
  }

  static final NativeFinalizer _finalizer = NativeFinalizer(
    addresses.zxc_task_release.cast(),
  );

  /// The camera.
  final CameraCoreImpl core;

  /// The task in the core. Lives as long as this does, for its [stats].
  final Pointer<zxc_task> pointer;

  final Completer<void> _started = Completer();
  final Completer<void> _done = Completer();

  /// Synchronous, so that nothing is on its way when the task is turned off.
  final StreamController<R> _results = StreamController.broadcast(sync: true);

  /// The number of the first frame whose results count.
  int since = 0;

  bool _enabled = true;
  double? _maxRate;

  /// Whether [cancel] was called.
  bool cancelled = false;

  @override
  Stream<R> get results => _results.stream;

  @override
  bool get enabled => _enabled;

  @override
  set enabled(bool value) {
    _enabled = value;
    since = zxc_task_set_enabled(pointer, value);
    core.tasksChanged();
  }

  @override
  double? get maxRate => _maxRate;

  @override
  set maxRate(double? value) {
    checkRate(value);
    zxc_task_set_max_rate(pointer, value ?? 0);
    _maxRate = value;
  }

  @override
  ZxTaskStats get stats => using((arena) {
    final stats = arena<zxc_task_stats>();
    zxc_task_get_stats(pointer, stats);
    return ZxTaskStats(
      processed: stats.ref.processed,
      skipped: stats.ref.skipped,
      failed: stats.ref.failed,
      resultsLost: stats.ref.results_lost,
      processingTime: durationOfNative(stats.ref.processing_ns),
      latency: durationOfNative(stats.ref.latency_ns),
    );
  });

  @override
  Future<void> get started => _started.future;

  @override
  Future<void> get done => _done.future;

  @override
  Future<void> cancel() {
    if (!cancelled) {
      cancelled = true;
      zxc_task_cancel(pointer);
      core.tasksChanged();
      onCancel();
    }
    // An error is for those who listen to `done`.
    return _done.future.then((_) {}, onError: (_) {});
  }

  /// Called once, if the task is cancelled before it ends.
  void onCancel() {}

  /// The processor gets frames.
  void start() {
    if (!_started.isCompleted) {
      _started.complete();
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
    zxc_task_cancel(pointer);
    core
      ..tasks.remove(this)
      ..tasksChanged();
    start();
    if (error == null) {
      _done.complete();
    } else {
      _done.completeError(error, stackTrace);
    }
    unawaited(_results.close());
  }
}

/// A task that a native processor runs.
abstract base class _ProcessorTask<R extends Object> extends NativeTask<R> {
  _ProcessorTask(CameraCoreImpl core, double? maxRate)
    : this._(core, RawReceivePort(), maxRate);

  _ProcessorTask._(super.core, this._port, super.maxRate) : super(port: _port) {
    _port.handler = (_) => _takeResult();
  }

  final RawReceivePort _port;

  /// Runs the task, or throws.
  void run(int error) {
    if (error == ZXC_OK) {
      start();
      return;
    }
    end();
    throw switch (error) {
      ZXC_ERROR_NULL => ArgumentError.value(
        nullptr,
        'processor',
        'null, or out of memory',
      ),
      ZXC_ERROR_IN_USE => ArgumentError.value(
        null,
        'processor',
        'added before',
      ),
      ZXC_ERROR_ABI => const ZxCameraException(
        ZxCameraErrorCode.unsupported,
        'The processor was made for another version of zxc_processor.h.',
      ),
      ZXC_ERROR_INVALID => ArgumentError.value(
        null,
        'processor',
        'lacks functions',
      ),
      ZXC_ERROR_ENDED => StateError('The camera was disposed of.'),
      _ => const ZxCameraException(
        ZxCameraErrorCode.failed,
        'out of memory or threads',
      ),
    };
  }

  /// Takes a result.
  void onResult(zxc_result result);

  /// Takes an error.
  void onError(String message);

  @override
  void end([Object? error, StackTrace? stackTrace]) {
    _port.close();
    super.end(error, stackTrace);
  }

  /// Whether the results stay in the core for now.
  bool get _leavesResults => false;

  /// Whether the core was asked for the next result, and has not given it.
  bool _asked = false;

  /// One at a time: others have their turn before the next one.
  void _takeResult() => using((arena) {
    if (_leavesResults) {
      return;
    }
    final result = arena<zxc_result>();
    final took = zxc_task_take_result(pointer, result);
    _asked = took == ZXC_TOOK_NOTHING;
    if (took == ZXC_TOOK_NOTHING) {
      // The core tells when there is something again.
      return;
    }
    if (took == ZXC_TOOK_END) {
      end();
      return;
    }
    _port.sendPort.send(null);
    if (took == ZXC_TOOK_RESULT) {
      onResult(result.ref);
    } else {
      onError(utf8.decode(bytesOfNative(result.ref), allowMalformed: true));
    }
  });
}

/// The results of a processor of the app.
final class ProcessorTask<R extends Object> extends _ProcessorTask<R> {
  /// Runs [processor], or throws.
  ProcessorTask(
    super.core,
    Pointer<zxc_processor> processor,
    this._onResult,
    this._onError,
    super.maxRate,
  ) {
    run(zxc_task_run(pointer, processor));
    _takesMessages = processor.ref.message != nullptr;
  }

  final R? Function(Uint8List bytes, ZxFrameGeometry, Duration, int) _onResult;
  final Object Function(String message) _onError;
  late final bool _takesMessages;

  @override
  void send(Object? message) {
    if (cancelled) {
      return;
    }
    if (!_takesMessages) {
      throw UnsupportedError('The processor takes no messages.');
    }
    if (message is! Uint8List) {
      throw ArgumentError.value(message, 'message', 'not a Uint8List');
    }
    zxc_task_send(pointer, message.address.cast(), message.length);
  }

  @override
  void onResult(zxc_result result) {
    final bytes = bytesOfNative(result);
    try {
      final value = _onResult(
        bytes,
        wholeOfNative(result),
        durationOfNative(result.time_ns),
        result.sequence,
      );
      if (value != null) {
        emit(value);
      }
    } on Object catch (error, stackTrace) {
      emitError(error, stackTrace);
    }
  }

  @override
  void onError(String message) => emitError(_onError(message));
}

/// The geometry of the frame of a result.
ZxFrameGeometry wholeOfNative(zxc_result result) => ZxFrameGeometry(
  width: result.frame_width,
  height: result.frame_height,
  rotation: result.rotation,
  mirrored: result.mirrored != 0,
);

/// The images of a stream.
final class ImageTask extends _ProcessorTask<ZxImage> {
  /// Makes images, or throws.
  ImageTask(super.core, this._request, super.maxRate) {
    run(
      using((arena) => zxc_task_run_images(pointer, _request.toNative(arena))),
    );
  }

  /// How long the listener may be away before no frames are asked for.
  static const _patience = Duration(seconds: 1);

  final ImageRequest _request;

  bool _held = false;
  Timer? _away;

  @override
  bool get _leavesResults => _held;

  /// The listener takes no images for now. None is made for it: the core makes
  /// the next one when it is asked for. The camera goes on making frames for a
  /// while, for a listener that stops at each image comes back soon.
  void hold() {
    if (_held || cancelled) {
      return;
    }
    _held = true;
    _away = Timer(_patience, () => enabled = false);
  }

  /// The listener takes images again: the next one is of the last frame.
  void resume() {
    if (!_held) {
      return;
    }
    _letGo();
    if (!enabled) {
      enabled = true;
    } else if (_asked) {
      // It stopped while the core was to make an image: that one is old now.
      zxc_task_set_enabled(pointer, false);
      since = zxc_task_set_enabled(pointer, true);
    }
    _takeResult();
  }

  void _letGo() {
    _held = false;
    _away?.cancel();
    _away = null;
  }

  @override
  void onCancel() {
    if (_held) {
      // To take the end.
      _letGo();
      _takeResult();
    }
  }

  @override
  void end([Object? error, StackTrace? stackTrace]) {
    _letGo();
    super.end(error, stackTrace);
  }

  @override
  void send(Object? message) =>
      throw UnsupportedError('The task takes no messages.');

  @override
  void onResult(zxc_result result) {
    final whole = wholeOfNative(result);
    final part = ZxFrameGeometry(
      width: result.crop_width,
      height: result.crop_height,
      rotation: whole.rotation,
      mirrored: whole.mirrored,
      region: Rect.fromLTWH(
        result.crop_x / whole.width,
        result.crop_y / whole.height,
        result.crop_width / whole.width,
        result.crop_height / whole.height,
      ),
    );
    emit(imageOfNative(result, part, upright: _request.upright));
  }

  @override
  void onError(String message) =>
      emitError(ZxCameraException(ZxCameraErrorCode.failed, message));
}
