import 'dart:typed_data';

import 'package:meta/meta.dart';

/// A WebAssembly module with frame processors of `zxc_processor.h`, for
/// `ZxCamera.addWasmProcessor`.
///
/// It is fetched and compiled once, the first time a processor of it is added,
/// and kept for the next ones.
@immutable
final class ZxWasmModule {
  /// The module in the app's assets, by the key that `pubspec.yaml` gives it:
  /// `packages/edges/web/edges.wasm` for one of the package `edges`.
  const ZxWasmModule.asset(String key) : asset = key, url = null, bytes = null;

  /// The module at [url], which the page may fetch.
  const ZxWasmModule.url(Uri this.url) : asset = null, bytes = null;

  /// The module in [bytes].
  const ZxWasmModule.bytes(Uint8List this.bytes) : asset = null, url = null;

  /// The key of an asset, or null.
  final String? asset;

  /// An address, or null.
  final Uri? url;

  /// The module itself, or null.
  final Uint8List? bytes;

  @override
  bool operator ==(Object other) =>
      other is ZxWasmModule &&
      other.asset == asset &&
      other.url == url &&
      identical(other.bytes, bytes);

  @override
  int get hashCode =>
      Object.hash(asset, url, bytes == null ? null : identityHashCode(bytes));

  @override
  String toString() => switch (this) {
    ZxWasmModule(:final asset?) => 'ZxWasmModule.asset($asset)',
    ZxWasmModule(:final url?) => 'ZxWasmModule.url($url)',
    _ => 'ZxWasmModule.bytes(${bytes!.length} bytes)',
  };
}
