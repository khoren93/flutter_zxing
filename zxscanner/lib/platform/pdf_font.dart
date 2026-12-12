import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:http/http.dart' as http;

import 'pdf_font/pdf_font_store.dart';

/// The font for the Cyrillic and Armenian letters of the app's PDFs: not in
/// the app, downloaded from the library's site when the user agrees, and
/// kept on the device, on the web until the page is closed (see
/// `tool/pdf_font.sh` of the repository).
const String pdfFontSite = 'khoren.dev';

/// The size of the font the site serves, for the question before the
/// download: the manifest gives the exact one.
const int pdfFontExpectedSize = 63052;

/// The font could not be downloaded, or what came was not the font the
/// manifest names.
class PdfFontUnavailable implements Exception {
  const PdfFontUnavailable(this.reason);

  final String reason;

  @override
  String toString() => 'PdfFontUnavailable($reason)';
}

/// Downloads the PDF font. Only called after the user agreed.
abstract class PdfFontSource {
  /// The font file, checked against its manifest. Throws
  /// [PdfFontUnavailable].
  Future<Uint8List> download();
}

/// [PdfFontSource] over HTTPS from the library's site: the manifest, then
/// the file it names, whose size and SHA-256 must match. It names itself
/// only by the app and sends nothing about the user.
class HttpPdfFontSource implements PdfFontSource {
  HttpPdfFontSource({http.Client? client, Uri? manifest})
    : _client = client ?? http.Client(),
      _manifest = manifest ?? defaultManifest;

  /// The manifest: the font's file name, size and SHA-256.
  static final Uri defaultManifest = Uri.parse(
    'https://$pdfFontSite/flutter_zxing/fonts/pdf-font.json',
  );

  /// Larger than any font the manifest may name.
  static const int maxSize = 4 << 20;

  static const Map<String, String> _headers = <String, String>{
    'User-Agent': 'ZXScanner/2.0 (+https://github.com/khoren93/flutter_zxing)',
  };

  final http.Client _client;
  final Uri _manifest;

  @override
  Future<Uint8List> download() async {
    final Object? json;
    try {
      json = jsonDecode(utf8.decode((await _get(_manifest)).bodyBytes));
    } on FormatException {
      throw const PdfFontUnavailable('The manifest is not JSON');
    }
    final (String file, int size, String sha) = switch (json) {
      {
        'font': {
          'file': final String file,
          'size': final int size,
          'sha256': final String sha,
        },
      }
          when RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]*\.ttf$').hasMatch(file) &&
              size > 0 &&
              size <= maxSize &&
              RegExp(r'^[0-9a-f]{64}$').hasMatch(sha) =>
        (file, size, sha),
      _ => throw const PdfFontUnavailable('The manifest names no font'),
    };
    final Uint8List bytes = (await _get(_manifest.resolve(file))).bodyBytes;
    if (bytes.length != size) {
      throw PdfFontUnavailable('$file has ${bytes.length} bytes, not $size');
    }
    if (sha256.convert(bytes).toString() != sha) {
      throw PdfFontUnavailable('$file does not match its SHA-256');
    }
    try {
      PdfFont(bytes);
    } on Object {
      throw PdfFontUnavailable('$file is not a font PDFs can embed');
    }
    return bytes;
  }

  Future<http.Response> _get(Uri uri) async {
    final http.Response r;
    try {
      r = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 30));
    } on Object catch (e) {
      throw PdfFontUnavailable('$uri: $e');
    }
    if (r.statusCode != 200) {
      throw PdfFontUnavailable('$uri: HTTP ${r.statusCode}');
    }
    if (r.bodyBytes.length > maxSize) {
      throw PdfFontUnavailable('$uri is too large');
    }
    return r;
  }
}

/// Keeps the downloaded font: in the app's support folder, in memory on
/// the web.
abstract class PdfFontStore {
  /// The font, or `null` when there is none.
  Future<Uint8List?> read();

  Future<void> write(Uint8List font);

  Future<void> delete();
}

/// [PdfFontStore] in memory: the web keeps the font until the page is
/// closed; tests use it too.
class MemoryPdfFontStore implements PdfFontStore {
  MemoryPdfFontStore([this.font]);

  Uint8List? font;

  @override
  Future<Uint8List?> read() async => font;

  @override
  Future<void> write(Uint8List font) async => this.font = font;

  @override
  Future<void> delete() async => font = null;
}

/// Where the PDF font comes from; tests override it.
final Provider<PdfFontSource> pdfFontSourceProvider = Provider<PdfFontSource>(
  (Ref ref) => HttpPdfFontSource(),
);

/// Where the PDF font is kept; tests override it.
final Provider<PdfFontStore> pdfFontStoreProvider = Provider<PdfFontStore>(
  (Ref ref) => systemPdfFontStore(),
);
