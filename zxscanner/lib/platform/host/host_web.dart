import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'host_types.dart';

/// Hands [bytes] to the browser as a file called [name]: downloaded, which
/// opens contact cards and events in their apps on phones, or with [view]
/// shown in a new tab, where a PDF prints. A blocked tab downloads instead.
Future<bool> handFile(
  Uint8List bytes,
  String name,
  String mimeType, {
  bool view = false,
}) async {
  final web.Blob blob = web.Blob(
    <JSAny>[bytes.toJS].toJS,
    web.BlobPropertyBag(type: mimeType),
  );
  final String url = web.URL.createObjectURL(blob);
  // Long enough for the tab or the download to read it.
  Timer(const Duration(minutes: 1), () => web.URL.revokeObjectURL(url));
  if (view && web.window.open(url, '_blank') != null) {
    return true;
  }
  final web.HTMLAnchorElement link = web.HTMLAnchorElement()
    ..href = url
    ..download = name;
  link.click();
  return true;
}

/// Writes a temporary file: browsers have no files.
Future<String?> writeTempFile(String name, Uint8List bytes) async => null;

/// Runs a program: browsers run none.
Future<CommandRun?> runCommand(String program, List<String> arguments) async =>
    null;

/// The value of an environment variable: browsers have none.
String? environmentValue(String name) => null;
