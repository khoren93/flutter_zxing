import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;

import 'package:web/web.dart' as web;

import '../camera/camera_exception.dart';
import '../frames/frame_geometry.dart';
import '../frames/native_result.dart';
import '../frames/pixel_format.dart';
import '../frames/wasm_module.dart';
import 'task_web.dart';

/// What a processor in WebAssembly is told of a frame.
final class FrameMeta {
  /// Creates what is told of frame [sequence].
  const FrameMeta({
    required this.geometry,
    required this.colorMatrix,
    required this.fullRange,
    required this.time,
    required this.sequence,
  });

  /// Its size, and how it is shown.
  final ZxFrameGeometry geometry;

  /// See `zxc_frame.color_matrix`.
  final ZxColorMatrix colorMatrix;

  /// See `zxc_frame.full_range`.
  final bool fullRange;

  /// When it was captured, on the clock of `coreNow`.
  final Duration time;

  /// Its number.
  final int sequence;

  JSObject get _js => JSObject()
    ..['width'] = geometry.width.toJS
    ..['height'] = geometry.height.toJS
    ..['rotation'] = geometry.rotation.toJS
    ..['mirrored'] = geometry.mirrored.toJS
    ..['colorMatrix'] = switch (colorMatrix) {
      ZxColorMatrix.bt601 => 1,
      ZxColorMatrix.bt709 => 2,
      ZxColorMatrix.bt2020 => 3,
    }.toJS
    ..['fullRange'] = fullRange.toJS
    ..['timeNs'] = (time.inMicroseconds * 1000).toJS
    ..['sequence'] = sequence.toJS;
}

/// A frame for a processor in WebAssembly: a clone of the browser's frame,
/// which its worker copies, or pixels that the core copied.
final class WasmFrame implements HeldFrame {
  /// A clone of a frame of the browser, which [release] closes unless it was
  /// sent.
  WasmFrame.video(web.VideoFrame this._video, this.meta, this._release)
    : _shared = null;

  /// Pixels that the core copied, which pixel tasks may share.
  WasmFrame.shared(SharedFrame this._shared, this.meta)
    : _video = null,
      _release = _shared.release;

  web.VideoFrame? _video;
  final SharedFrame? _shared;
  final void Function() _release;

  /// What the processor is told of it.
  final FrameMeta meta;

  @override
  Duration get time => meta.time;

  @override
  int get sequence => meta.sequence;

  @override
  void release() {
    _video?.close();
    _video = null;
    _release();
  }
}

/// The compiled modules, by where they come from: compiled once.
final Map<Object, Future<JSObject>> _modules = {};

@JS('WebAssembly.compile')
external JSPromise<JSObject> _compile(JSAny bytes);

Future<JSObject> _moduleOf(ZxWasmModule module) {
  final key = module.asset ?? module.url ?? module.bytes!;
  return _modules[key] ??= () async {
    try {
      final JSAny bytes;
      if (module.bytes case final given?) {
        bytes = given.toJS;
      } else {
        final url =
            module.url?.toString() ??
            ui_web.assetManager.getAssetUrl(module.asset!);
        final response = await web.window.fetch(url.toJS).toDart;
        if (!response.ok) {
          throw ZxCameraException(
            ZxCameraErrorCode.failed,
            '${response.status} for the module $module',
          );
        }
        bytes = await response.arrayBuffer().toDart;
      }
      return await _compile(bytes).toDart;
    } on ZxCameraException {
      unawaited(_modules.remove(key));
      rethrow;
    } on Object catch (error) {
      unawaited(_modules.remove(key));
      throw ZxCameraException(
        ZxCameraErrorCode.failed,
        'the module $module did not compile: $error',
      );
    }
  }();
}

/// A processor of `zxc_processor.h` in WebAssembly, in a worker of its own:
/// `assets/web/zxc_processor_worker.js`.
final class WasmTask<R extends Object> extends WebTask<R, WasmFrame> {
  /// Fetches and compiles the module if it has not been, and starts the
  /// processor that its export `create` makes.
  WasmTask(super.hub, this._module, this._create, this._decode, super.maxRate) {
    unawaited(_start());
  }

  /// See `ProcessorTask` natively.
  static const _patience = Duration(seconds: 5);

  final ZxWasmModule _module;
  final String _create;
  final R? Function(ZxNativeResult result) _decode;

  web.Worker? _worker;
  bool _posted = false;
  bool? _takesMessages;
  final List<Uint8List> _early = [];
  Completer<JSObject>? _frame;
  final Completer<void> _stopped = Completer();

  Future<void> _start() async {
    final JSObject module;
    try {
      module = await _moduleOf(_module);
    } on Object catch (error, stackTrace) {
      end(error, stackTrace);
      return;
    }
    if (cancelled) {
      end();
      return;
    }
    final worker = _worker = web.Worker(
      ui_web.assetManager
          .getAssetUrl('packages/zx_camera/assets/web/zxc_processor_worker.js')
          .toJS,
    );
    worker
      ..onmessage = ((web.MessageEvent event) => _reply(
        event.data! as JSObject,
      )).toJS
      ..onerror = ((web.Event _) => _broke(
        'the worker of zx_camera did not run',
      )).toJS;
    worker.postMessage(
      JSObject()
        ..['type'] = 'start'.toJS
        ..['module'] = module
        ..['create'] = _create.toJS
        ..['origin'] = web.window.performance.timeOrigin.toJS,
    );
    _posted = true;
    for (final message in _early) {
      _post(message);
    }
  }

  void _reply(JSObject reply) {
    final type = (reply['type']! as JSString).toDart;
    switch (type) {
      case 'started':
        final takes = _takesMessages = (reply['messages']! as JSBoolean).toDart;
        if (!takes && _early.isNotEmpty) {
          emitError(UnsupportedError('The processor takes no messages.'));
        }
        _early.clear();
        // Cancelled while it started: it stops as it is told next.
        if (!cancelled) {
          start();
        }
      case 'refused':
        final message = (reply['message']! as JSString).toDart;
        _terminate();
        end(
          ZxCameraException(
            message.contains('ABI version')
                ? ZxCameraErrorCode.unsupported
                : ZxCameraErrorCode.failed,
            message,
          ),
        );
      case 'done':
        _answer(reply);
      case 'messaged':
        _failures(reply, counts: true);
        if (reply['error'] case final JSString error) {
          _broke(error.toDart);
        }
      case 'stopped':
        if (!_stopped.isCompleted) _stopped.complete();
    }
  }

  void _failures(JSObject reply, {required bool counts}) {
    final fails = (reply['fails']! as JSArray<JSString>).toDart;
    if (!counts || !enabled) {
      return;
    }
    for (final fail in fails) {
      emitError(ZxNativeException(fail.toDart));
    }
  }

  /// The processor cannot go on.
  void _broke(String message) {
    _terminate();
    _answer(JSObject());
    end(ZxCameraException(ZxCameraErrorCode.failed, message));
  }

  /// The frame in work is done, or will not be.
  void _answer(JSObject reply) {
    final frame = _frame;
    if (frame != null && !frame.isCompleted) {
      frame.complete(reply);
    }
  }

  void _terminate() {
    _worker?.terminate();
    _worker = null;
    if (!_stopped.isCompleted) _stopped.complete();
  }

  @override
  Future<Duration?> work(WasmFrame frame, bool counts) async {
    final worker = _worker;
    if (worker == null) {
      return Duration.zero;
    }
    final request = JSObject()
      ..['type'] = 'frame'.toJS
      ..['meta'] = frame.meta._js;
    final done = _frame = Completer();
    if (frame._video case final video?) {
      // Sent, and closed there.
      frame._video = null;
      request['video'] = video;
      worker.postMessage(request, [video].toJS);
    } else {
      final pixels = frame._shared!.make();
      try {
        request
          ..['bytes'] = pixels.source
          ..['format'] = _format(pixels.format).toJS
          ..['planes'] = [
            for (final layout in pixels.layouts)
              JSObject()
                ..['offset'] = layout.offset.toJS
                ..['width'] = layout.width.toJS
                ..['height'] = layout.height.toJS
                ..['rowStride'] = layout.bytesPerRow.toJS
                ..['pixelStride'] = layout.bytesPerPixel.toJS,
          ].toJS;
        // Copied: the core's buffer stays.
        worker.postMessage(request);
      } finally {
        pixels.end();
      }
    }
    final reply = await done.future;
    _frame = null;
    if (reply['type'] == null) {
      return Duration.zero;
    }
    _results(reply, frame.meta, counts: counts);
    _failures(reply, counts: counts);
    if (reply['error'] case final JSString error) {
      _broke(error.toDart);
    }
    return Duration(microseconds: (reply['micros']! as JSNumber).toDartInt);
  }

  void _results(JSObject reply, FrameMeta meta, {required bool counts}) {
    final results = (reply['results']! as JSArray<JSArrayBuffer>).toDart;
    if (!counts || !enabled) {
      return;
    }
    for (final buffer in results) {
      try {
        final result = _decode(
          ZxNativeResult(
            bytes: buffer.toDart.asUint8List(),
            geometry: meta.geometry,
            time: meta.time,
            sequence: meta.sequence,
          ),
        );
        if (result != null) {
          emit(result);
        }
      } on Object catch (error, stackTrace) {
        countFailure();
        emitError(error, stackTrace);
      }
    }
  }

  static int _format(ZxPixelFormat format) => switch (format) {
    ZxPixelFormat.gray => 1,
    ZxPixelFormat.yuv420 => 2,
    ZxPixelFormat.nv12 => 3,
    ZxPixelFormat.nv21 => 4,
    ZxPixelFormat.i420 => 5,
    ZxPixelFormat.rgba => 6,
    ZxPixelFormat.bgra => 7,
    ZxPixelFormat.rgb => throw ArgumentError.value(format, 'format'),
  };

  @override
  void send(Object? message) {
    if (cancelled) {
      return;
    }
    if (_takesMessages == false) {
      throw UnsupportedError('The processor takes no messages.');
    }
    if (message is! Uint8List) {
      throw ArgumentError.value(message, 'message', 'not a Uint8List');
    }
    // A copy: the caller may change it.
    final copy = Uint8List.fromList(message);
    if (_posted) {
      _post(copy);
    } else {
      _early.add(copy);
    }
  }

  void _post(Uint8List message) {
    final buffer = message.buffer.toJS;
    _worker?.postMessage(
      JSObject()
        ..['type'] = 'message'.toJS
        ..['bytes'] = buffer,
      [buffer].toJS,
    );
  }

  @override
  Future<void> stop() async {
    final worker = _worker;
    if (worker == null) {
      return;
    }
    worker.postMessage(JSObject()..['type'] = 'stop'.toJS);
    // One that does not stop in time is ended all the same.
    await Future.any([_stopped.future, Future<void>.delayed(_patience)]);
    _terminate();
  }

  @override
  void end([Object? error, StackTrace? stackTrace]) {
    if (error != null) {
      _terminate();
    }
    super.end(error, stackTrace);
  }
}
