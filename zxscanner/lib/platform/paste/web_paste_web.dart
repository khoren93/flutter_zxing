import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import '../../features/import/import_models.dart';
import '../file_limits.dart';

/// Calls [onPaste] with the pictures, PDFs or text of each paste in the
/// page (⌘V, Ctrl+V, the browser's menu): the browser gives them without
/// asking. [onPaste] gets a function that names a paste without a file
/// name, such as text, and gives what was pasted.
void Function() listenToPaste(
  void Function(List<ImportFile> Function(String name) files) onPaste,
) {
  Future<void> handle(web.ClipboardEvent event) async {
    final web.DataTransfer? data = event.clipboardData;
    if (data == null) {
      return;
    }
    // The bytes are `null` for a file larger than the app reads.
    final List<(String, ImportKind, Uint8List?)> files =
        <(String, ImportKind, Uint8List?)>[];
    final web.FileList list = data.files;
    final String text = data.getData('text/plain').trim();
    for (int i = 0; i < list.length; i++) {
      final web.File? file = list.item(i);
      if (file == null) {
        continue;
      }
      final ImportKind? kind =
          importKindOf(file.name) ??
          (file.type.startsWith('image/') ? ImportKind.image : null) ??
          (file.type == 'application/pdf' ? ImportKind.pdf : null);
      if (kind == null) {
        continue;
      }
      if (!FileLimit.picture.allows(file.size)) {
        files.add((file.name, kind, null));
        continue;
      }
      final JSArrayBuffer buffer = await file.arrayBuffer().toDart;
      files.add((file.name, kind, buffer.toDart.asUint8List()));
    }
    onPaste(
      (String name) => <ImportFile>[
        for (final (String fileName, ImportKind kind, Uint8List? bytes)
            in files)
          if (bytes == null)
            ImportFile.tooLarge(
              name: fileName.isEmpty ? name : fileName,
              kind: kind,
            )
          else
            ImportFile.data(
              name: fileName.isEmpty ? name : fileName,
              kind: kind,
              bytes: bytes,
            ),
        if (files.isEmpty && text.isNotEmpty) ImportFile.text(text, name: name),
      ],
    );
  }

  void paste(web.ClipboardEvent event) => unawaited(handle(event));
  final JSExportedDartFunction<void Function(web.ClipboardEvent)> listener =
      paste.toJS;
  web.document.addEventListener('paste', listener);
  return () => web.document.removeEventListener('paste', listener);
}
