import 'dart:io';
import 'dart:typed_data';

import 'package:zxscanner/platform/pdf_font.dart';

/// A TrueType font with Latin and Cyrillic letters (no Armenian) for the
/// tests: the app's own JetBrains Mono, in place of the font of the site.
Uint8List testPdfFont() =>
    File('assets/fonts/JetBrainsMono.ttf').readAsBytesSync();

/// A [PdfFontSource] that gives [font], or fails without one: tests never
/// go online.
class FakePdfFontSource implements PdfFontSource {
  FakePdfFontSource({this.font});

  Uint8List? font;

  /// How many times the font was downloaded.
  int downloads = 0;

  @override
  Future<Uint8List> download() async {
    downloads++;
    final Uint8List? f = font;
    if (f == null) {
      throw const PdfFontUnavailable('offline');
    }
    return f;
  }
}
