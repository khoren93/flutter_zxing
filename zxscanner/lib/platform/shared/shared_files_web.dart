import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../../features/import/import_models.dart';
import '../file_limits.dart';

/// The cache the service worker (`tool/sw.js`) keeps shared files in until
/// the app takes them.
const String _cacheName = 'zxs-shared';

/// The files and text shared to the installed web app (Web Share Target),
/// taken out of the service worker's cache: each is read once. Empty where
/// the browser has no cache storage (an insecure page) or nothing was
/// shared.
Future<List<ImportFile>> takeSharedFiles() async {
  final List<ImportFile> files = <ImportFile>[];
  try {
    final web.Cache cache = await web.window.caches.open(_cacheName).toDart;
    final List<web.Request> keys = (await cache.keys().toDart).toDart;
    for (final web.Request key in keys) {
      final web.Response? response = await cache.match(key).toDart;
      await cache.delete(key).toDart;
      if (response == null) {
        continue;
      }
      final String type = response.headers.get('Content-Type') ?? '';
      final String name = Uri.decodeComponent(
        response.headers.get('X-Name') ?? 'Shared',
      );
      if (type.startsWith('text/plain')) {
        final String text = (await response.text().toDart).toDart;
        if (text.trim().isNotEmpty) {
          files.add(ImportFile.text(text, name: name));
        }
        continue;
      }
      final ImportKind kind =
          type == 'application/pdf' || importKindOf(name) == ImportKind.pdf
          ? ImportKind.pdf
          : ImportKind.image;
      // The size is known before the bytes come into the app.
      final web.Blob blob = await response.blob().toDart;
      final ImportFile? file = await importFileWithin(
        name: name,
        kind: kind,
        size: blob.size,
        read: () async =>
            (await blob.arrayBuffer().toDart).toDart.asUint8List(),
      );
      if (file != null) {
        files.add(file);
      }
    }
  } on Object {
    // No cache storage here: nothing was shared.
  }
  return files;
}

/// Browsers give no paths: everything shared comes through
/// [takeSharedFiles].
Future<ImportFile?> readSharedFile(
  String path, {
  String? name,
  String? mime,
  bool temporary = false,
}) async => null;
