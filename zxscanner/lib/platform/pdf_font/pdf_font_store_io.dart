import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import '../pdf_font.dart';

/// The font in the app's support folder (not backed up as a document).
PdfFontStore systemPdfFontStore() => const _FilePdfFontStore();

class _FilePdfFontStore implements PdfFontStore {
  const _FilePdfFontStore();

  Future<File> _file() async => File(
    '${(await getApplicationSupportDirectory()).path}'
    '${Platform.pathSeparator}pdf-font.ttf',
  );

  @override
  Future<Uint8List?> read() async {
    try {
      final File file = await _file();
      return file.existsSync() ? await file.readAsBytes() : null;
    } on Object {
      return null;
    }
  }

  @override
  Future<void> write(Uint8List font) async {
    final File file = await _file();
    await file.parent.create(recursive: true);
    // Whole or not at all: a font cut short by a crash is not kept.
    final File part = File('${file.path}.part');
    await part.writeAsBytes(font, flush: true);
    await part.rename(file.path);
  }

  @override
  Future<void> delete() async {
    final File file = await _file();
    if (file.existsSync()) {
      await file.delete();
    }
  }
}
