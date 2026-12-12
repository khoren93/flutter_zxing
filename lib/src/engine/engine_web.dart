// The engine on the web: fzx compiled to WebAssembly, running in a module
// Web Worker (assets/web/fzx_worker.js). Input buffers are transferred to the
// worker, results come back as the raw fzx result buffer.
import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math' as math;
import 'dart:ui' show Rect;
import 'dart:ui_web' as ui_web;

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

import '../errors.dart';
import '../reading/pixel_buffer.dart';
import 'engine.dart';
import 'engine_protocol.dart';
import 'result_codec.dart';

/// Starts the engine worker.
Future<EngineBackend> spawnBackend(String name) => WebBackend.spawn(name);

/// URL of a file in this package's `assets/web/`.
String engineAssetUrl(String file) =>
    ui_web.assetManager.getAssetUrl('packages/flutter_zxing/assets/web/$file');

extension type _Message._(JSObject _) implements JSObject {
  external String? get type;
  external int? get id;
  external int? get code;
  external String? get error;
  external JSArrayBuffer? get buffer;
  external double? get ms;
  external int? get abi;
  external String? get version;
}

// The engine workers of this page, in debug builds: a hot restart starts
// Dart again but leaves the page's workers running, each with its
// WebAssembly heap. They are listed on the page's global object, which
// outlives the restart, and the first worker started after it terminates
// those of the run before.
const String _workersKey = '__flutterZxingEngineWorkers';

/// Whether this run has terminated the workers of the run before.
bool _workersCleaned = false;

List<web.Worker> get _workers {
  final JSAny? list = globalContext.getProperty(_workersKey.toJS);
  return list != null && list.isA<JSArray<web.Worker>>()
      ? (list as JSArray<web.Worker>).toDart
      : <web.Worker>[];
}

set _workers(List<web.Worker> list) =>
    globalContext.setProperty(_workersKey.toJS, list.toJS);

/// Lists [worker] for the next hot restart (debug builds only).
void _keepWorker(web.Worker worker) {
  if (!kDebugMode) {
    return;
  }
  List<web.Worker> list = _workers;
  if (!_workersCleaned) {
    _workersCleaned = true;
    for (final web.Worker left in list) {
      left
        ..onmessage = null
        ..onerror = null
        ..terminate();
    }
    list = <web.Worker>[];
  }
  _workers = <web.Worker>[...list, worker];
}

/// Takes a terminated [worker] off the list.
void _forgetWorker(web.Worker worker) {
  if (!kDebugMode) {
    return;
  }
  _workers = <web.Worker>[
    for (final web.Worker w in _workers)
      if (!w.strictEquals(worker).toDart) w,
  ];
}

/// The engine in a Web Worker.
final class WebBackend implements EngineBackend {
  WebBackend._(this._worker);

  /// Starts the worker and waits until its WebAssembly module is ready.
  static Future<WebBackend> spawn(String name) async {
    final web.Worker worker = web.Worker(
      engineAssetUrl('fzx_worker.js').toJS,
      web.WorkerOptions(type: 'module', name: name),
    );
    _keepWorker(worker);
    final WebBackend backend = WebBackend._(worker);
    worker
      ..onmessage = backend._handleMessage.toJS
      ..onerror = backend._handleError.toJS;
    try {
      await backend._ready.future;
    } on Object {
      worker.terminate();
      rethrow;
    }
    return backend;
  }

  final web.Worker _worker;
  final Completer<String> _ready = Completer<String>();
  final Map<int, Completer<_Message>> _pending = <int, Completer<_Message>>{};
  final Completer<void> _done = Completer<void>();
  int _nextId = 0;
  String? _version;

  void _handleMessage(web.MessageEvent event) {
    final _Message message = event.data! as _Message;
    switch (message.type) {
      case 'ready':
        final int abi = message.abi ?? -1;
        if (abi != fzxExpectedAbiVersion) {
          _ready.completeError(
            EngineException(
              'The barcode engine WebAssembly module has ABI version $abi, '
              'this version of flutter_zxing needs $fzxExpectedAbiVersion. '
              'The browser may have cached an old module.',
            ),
          );
        } else {
          _version = message.version;
          _ready.complete(message.version ?? '');
        }
      case 'failed':
        _fail(
          EngineException(
            'The barcode engine failed to start: ${message.error}',
          ),
        );
      default:
        _pending.remove(message.id)?.complete(message);
    }
  }

  void _handleError(web.Event event) {
    final String detail = event.isA<web.ErrorEvent>()
        ? (event as web.ErrorEvent).message
        : 'the worker script could not be loaded';
    _fail(EngineException('The barcode engine failed: $detail'));
  }

  void _fail(EngineException error) {
    if (!_ready.isCompleted) {
      _ready.completeError(error);
    }
    _stopped(error);
  }

  void _stopped(EngineException error) {
    if (_done.isCompleted) {
      return;
    }
    _done.complete();
    _forgetWorker(_worker);
    // Also after a failure: the worker may still hold its WebAssembly heap.
    _worker
      ..onmessage = null
      ..onerror = null
      ..terminate();
    final List<Completer<_Message>> pending = _pending.values.toList();
    _pending.clear();
    for (final Completer<_Message> c in pending) {
      c.completeError(error);
    }
  }

  @override
  Future<void> get done => _done.future;

  Future<_Message> _call(
    JSObject request, [
    List<JSObject> transfer = const <JSObject>[],
  ]) async {
    if (_done.isCompleted) {
      throw const EngineException('The barcode engine stopped');
    }
    final int id = _nextId++;
    final Completer<_Message> completer = Completer<_Message>();
    _pending[id] = completer;
    request.setProperty('id'.toJS, id.toJS);
    _worker.postMessage(request, transfer.toJS);
    final _Message reply = await completer.future;
    final int code = reply.code ?? -5;
    if (code < 0) {
      throwFzxError(code, reply.error ?? 'Unknown error');
    }
    return reply;
  }

  EngineReadResult _readResult(_Message reply, {double? mirrorWidth}) =>
      _decoded(
        () => decodeBarcodes(
          reply.buffer!.toDart.asUint8List(),
          mirrorWidth: mirrorWidth,
        ).withEngineMicros(((reply.ms ?? 0) * 1000).round()),
      );

  /// [decode] of a result buffer, a corrupt buffer (a module of another
  /// version) as [EngineException], as on native platforms.
  static T _decoded<T>(T Function() decode) {
    try {
      return decode();
    } on ZxingException {
      rethrow;
    } on Object catch (e) {
      throw EngineException('The barcode engine returned a corrupt result: $e');
    }
  }

  /// [image] flipped left to right, tightly packed, its crop flipped too.
  static PixelBuffer _flipped(PixelBuffer image) {
    final int bpp = image.layout.bytesPerPixel;
    final int w = image.width;
    final int stride = image.rowStride ?? w * bpp;
    final Uint8List out = Uint8List(w * image.height * bpp);
    for (int y = 0; y < image.height; y++) {
      for (int x = 0; x < w; x++) {
        final int from = y * stride + (w - 1 - x) * bpp;
        out.setRange(
          (y * w + x) * bpp,
          (y * w + x + 1) * bpp,
          image.bytes,
          from,
        );
      }
    }
    final Rect? crop = image.crop;
    return PixelBuffer(
      out,
      width: w,
      height: image.height,
      layout: image.layout,
      crop: crop == null
          ? null
          : Rect.fromLTRB(w - crop.right, crop.top, w - crop.left, crop.bottom),
    );
  }

  static JSObject _options(EngineReadOptions o) =>
      <String, Object>{
            'formats': o.formats,
            'flags': o.flags,
            'binarizer': o.binarizer,
            'maxSymbols': o.maxSymbols,
            'minLineCount': o.minLineCount,
            'characterSet': o.characterSet,
          }.jsify()!
          as JSObject;

  /// A copy of [bytes] the worker can take ownership of.
  static JSArrayBuffer _transferable(Uint8List bytes) =>
      Uint8List.fromList(bytes).buffer.toJS;

  @override
  Future<EngineReadResult> readImage(
    Uint8List encodedImage,
    EngineReadOptions options,
  ) async {
    final JSArrayBuffer buffer = _transferable(encodedImage);
    final JSObject request = JSObject()
      ..setProperty('type'.toJS, 'readImage'.toJS)
      ..setProperty('buffer'.toJS, buffer)
      ..setProperty('options'.toJS, _options(options));
    return _readResult(await _call(request, <JSObject>[buffer]));
  }

  @override
  Future<EngineReadResult> readPixels(
    PixelBuffer pixels,
    EngineReadOptions options, {
    bool mirrored = false,
  }) async {
    // Web camera frames are never mirrored; this is for completeness.
    final PixelBuffer image = mirrored ? _flipped(pixels) : pixels;
    final JSArrayBuffer buffer = _transferable(image.bytes);
    final Rect? crop = image.crop;
    final JSObject request = JSObject()
      ..setProperty('type'.toJS, 'readPixels'.toJS)
      ..setProperty('buffer'.toJS, buffer)
      ..setProperty('width'.toJS, image.width.toJS)
      ..setProperty('height'.toJS, image.height.toJS)
      ..setProperty('rowStride'.toJS, (image.rowStride ?? 0).toJS)
      ..setProperty('layout'.toJS, image.layout.index.toJS)
      ..setProperty('options'.toJS, _options(options));
    if (crop != null) {
      request.setProperty('crop'.toJS, _jsCrop(crop));
    }
    return _readResult(
      await _call(request, <JSObject>[buffer]),
      mirrorWidth: mirrored ? image.width.toDouble() : null,
    );
  }

  /// [crop] in whole pixels, as the native engine takes it (`_Crop`): at
  /// least one pixel each way, since fzx_read reads a crop of width or
  /// height 0 as the whole image.
  static JSAny? _jsCrop(Rect crop) => <int>[
    crop.left.round(),
    crop.top.round(),
    math.max(1, crop.width.round()),
    math.max(1, crop.height.round()),
  ].jsify();

  /// Reads a camera frame captured as an `ImageBitmap`. The bitmap is
  /// transferred to the worker, or closed if the engine has stopped: the
  /// caller must not use it afterwards.
  Future<EngineReadResult> readBitmap(
    web.ImageBitmap bitmap,
    EngineReadOptions options, {
    Rect? crop,
  }) async {
    if (_done.isCompleted) {
      bitmap.close();
    }
    final JSObject request = JSObject()
      ..setProperty('type'.toJS, 'readBitmap'.toJS)
      ..setProperty('bitmap'.toJS, bitmap)
      ..setProperty('options'.toJS, _options(options));
    if (crop != null) {
      request.setProperty('crop'.toJS, _jsCrop(crop));
    }
    return _readResult(await _call(request, <JSObject>[bitmap]));
  }

  @override
  Future<EngineSymbol> write(
    Uint8List data, {
    required bool binary,
    required String format,
    required String options,
  }) async {
    final JSArrayBuffer buffer = _transferable(data);
    final JSObject request = JSObject()
      ..setProperty('type'.toJS, 'write'.toJS)
      ..setProperty('buffer'.toJS, buffer)
      ..setProperty('binary'.toJS, binary.toJS)
      ..setProperty('format'.toJS, format.toJS)
      ..setProperty('options'.toJS, options.toJS);
    final _Message reply = await _call(request, <JSObject>[buffer]);
    return _decoded(() => decodeSymbol(reply.buffer!.toDart.asUint8List()));
  }

  @override
  Future<EngineMerged> merge(Uint8List data, int characterSet) async {
    final JSArrayBuffer buffer = _transferable(data);
    final JSObject request = JSObject()
      ..setProperty('type'.toJS, 'merge'.toJS)
      ..setProperty('buffer'.toJS, buffer)
      ..setProperty('characterSet'.toJS, characterSet.toJS);
    final _Message reply = await _call(request, <JSObject>[buffer]);
    return _decoded(() => decodeMerged(reply.buffer!.toDart.asUint8List()));
  }

  @override
  Future<String> version() async => _version ?? await _ready.future;

  @override
  void dispose() {
    _stopped(const EngineException('The barcode engine was shut down'));
  }
}
