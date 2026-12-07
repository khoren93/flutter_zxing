import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;

import 'package:web/web.dart' as web;

/// The core's image conversion in WebAssembly: `assets/web/zxc.wasm`, built
/// from `src/zxc_image.c`. Loaded when the plugin is registered, so that it is
/// there by the time the first frame is.
final class WasmCore {
  WasmCore._(this._exports) : converter = _exports.converterCreate() {
    if (converter == 0) {
      throw const OutOfMemoryError();
    }
  }

  static WasmCore? _instance;
  static Future<WasmCore>? _loading;
  static Object? _error;

  /// The core, or a [StateError] if it has not been loaded (yet).
  static WasmCore get instance =>
      _instance ??
      (throw StateError(
        _error == null
            ? 'The image conversion of zx_camera is still being loaded.'
            : 'The image conversion of zx_camera did not load: $_error',
      ));

  /// Loads the core, once.
  static Future<WasmCore> load() => _loading ??= _load();

  static Future<WasmCore> _load() async {
    try {
      final url = ui_web.assetManager.getAssetUrl(
        'packages/zx_camera/assets/web/zxc.wasm',
      );
      final response = await web.window.fetch(url.toJS).toDart;
      if (!response.ok) {
        throw StateError('${response.status} for $url');
      }
      final bytes = await response.arrayBuffer().toDart;
      // A standalone module of Emscripten asks for this alone.
      final env = JSObject()
        ..['emscripten_notify_memory_growth'] = ((JSNumber _) {}).toJS;
      final imports = JSObject()..['env'] = env;
      final result = await _instantiate(bytes, imports).toDart;
      final exports = result.instance.exports;
      exports.initialize();
      return _instance = WasmCore._(exports);
    } on Object catch (error) {
      _error = error;
      _loading = null;
      rethrow;
    }
  }

  final _Exports _exports;

  /// The memory a conversion needs, kept for the next one.
  final int converter;

  /// All of the memory, as it is now: it moves when it grows.
  ByteBuffer get memory => source.toDart;

  /// The same, for JavaScript.
  JSArrayBuffer get source => _exports.memory.buffer;

  /// [size] bytes, or 0 if there is no memory for them.
  int alloc(int size) => _exports.malloc(size);

  /// Frees what [alloc] gave.
  void free(int address) => _exports.free(address);

  /// Frees a result of [convert].
  void freeResult(int address) => _exports.zxcFree(address);

  /// See `zxc_convert`.
  bool convert(int frame, int options, int out) =>
      _exports.convert(converter, frame, options, out) != 0;
}

@JS('WebAssembly.instantiate')
external JSPromise<_Result> _instantiate(JSArrayBuffer bytes, JSObject imports);

extension type _Result(JSObject _) implements JSObject {
  external _Instance get instance;
}

extension type _Instance(JSObject _) implements JSObject {
  external _Exports get exports;
}

extension type _Memory(JSObject _) implements JSObject {
  external JSArrayBuffer get buffer;
}

extension type _Exports(JSObject _) implements JSObject {
  external _Memory get memory;

  @JS('_initialize')
  external void initialize();

  external int malloc(int size);

  external void free(int address);

  @JS('zxc_free')
  external void zxcFree(int address);

  @JS('zxc_converter_create')
  external int converterCreate();

  @JS('zxc_convert')
  external int convert(int converter, int frame, int options, int out);
}
