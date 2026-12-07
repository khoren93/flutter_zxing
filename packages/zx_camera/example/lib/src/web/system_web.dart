// What the app measures of itself in a browser, which tells little: no CPU
// time, no energy, memory only in Chrome.
import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// The time the work and the preparing of its frames take on the main thread,
/// where all of the app's Dart runs on the web: the web's stand-in for CPU
/// time, measured the same way for both plugins.
abstract final class MainThread {
  static int _micros = 0;

  /// The work took [micros] more.
  static void add(int micros) => _micros += micros;
}

/// The main thread's time of the work so far, in seconds: see [MainThread].
double cpuSeconds() => MainThread._micros / 1e6;

/// Whether [cpuSeconds] is the CPU time of the app: not on the web.
const cpuCounted = false;

@JS('performance.memory')
external _Memory? get _memory;

extension type _Memory(JSObject _) implements JSObject {
  external double get usedJSHeapSize;
}

/// The memory of the page's JavaScript now, in bytes, where the browser tells
/// (Chrome); 0 elsewhere.
int memoryBytes() => _memory?.usedJSHeapSize.round() ?? 0;

/// Whether [memoryBytes] counts here.
final bool memoryCounted = _memory != null;

/// Nothing to give back on the web.
void trimMemory() {}

/// Browsers do not count energy.
double? energyJoules() => null;

/// Whether [energyJoules] counts here: not on the web.
const energyCounted = false;

/// The browser and its version, such as "Chrome 143".
String deviceModel() {
  final agent = web.window.navigator.userAgent;
  for (final (name, pattern) in [
    ('Edge', RegExp(r'Edg/(\d+)')),
    ('Firefox', RegExp(r'Firefox/(\d+)')),
    ('Chrome', RegExp(r'Chrome/(\d+)')),
    ('Safari', RegExp(r'Version/(\d+(?:\.\d+)?).*Safari')),
  ]) {
    if (pattern.firstMatch(agent) case final match?) {
      return '$name ${match.group(1)}';
    }
  }
  return 'Browser';
}

/// The platform of the browser, and how the app was compiled.
String systemName() =>
    'web ${web.window.navigator.platform} · '
    '${const bool.fromEnvironment('dart.tool.dart2wasm') ? 'dart2wasm' : 'dart2js'}';
