import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:pdfrx/pdfrx.dart';

import '../features/import/import_models.dart';

/// A PDF wants a password: none was given, or the one given was [wrong].
class PdfPasswordNeeded implements Exception {
  const PdfPasswordNeeded({required this.wrong});

  final bool wrong;
}

/// An open PDF, read a page at a time.
abstract interface class OpenPdf {
  int get pageCount;

  /// Reads page [index], from 0.
  Future<PageRead> readPage(int index);

  Future<void> close();
}

/// Reads codes in pictures and PDFs; tests put a fake in its place.
abstract interface class CodeReaders {
  /// Every code in an encoded picture. Throws [ImageDecodeException] for
  /// one that is not a picture.
  Future<List<Barcode>> readImage(Uint8List bytes);

  /// Every code in [part] of an encoded picture, [part] in fractions of
  /// its width and height (as the picture is shown, turned by its EXIF
  /// orientation). The part is enlarged first, so a code too small for the
  /// whole picture has a few pixels a module. Throws
  /// [ImageDecodeException] for one that is not a picture.
  Future<List<Barcode>> readPart(Uint8List bytes, Rect part);

  /// Opens a PDF. Throws [PdfPasswordNeeded] when it has a password and
  /// [password] is missing or wrong, and [FormatException] when it is not
  /// a PDF.
  Future<OpenPdf> openPdf(Uint8List bytes, {String? password});
}

/// The longest side a PDF page is drawn at to be read: small codes on an
/// A4 label sheet still have a few pixels a module.
const int _pageSide = 3000;

/// The longest side of a page's small picture.
const int _thumbSide = 240;

/// The longest side a part of a photo is enlarged to, at most
/// [_partEnlarge] times: a small code then has a few pixels a module.
const double _partSide = 1500;
const double _partEnlarge = 4;

/// [CodeReaders] with the library's reader and pdfrx.
class SystemCodeReaders implements CodeReaders {
  const SystemCodeReaders();

  static Future<void>? _pdfReady;

  @override
  Future<List<Barcode>> readImage(Uint8List bytes) =>
      const BarcodeReader().readAll(bytes);

  @override
  Future<List<Barcode>> readPart(Uint8List bytes, Rect part) async {
    final ui.Image image;
    try {
      final ui.Codec codec = await ui.instantiateImageCodec(bytes);
      image = (await codec.getNextFrame()).image;
      codec.dispose();
    } on Exception catch (e) {
      throw ImageDecodeException('$e');
    }
    try {
      final Rect whole = Rect.fromLTWH(
        0,
        0,
        image.width.toDouble(),
        image.height.toDouble(),
      );
      final Rect source = Rect.fromLTRB(
        part.left * image.width,
        part.top * image.height,
        part.right * image.width,
        part.bottom * image.height,
      ).intersect(whole);
      if (source.width < 1 || source.height < 1) {
        return const <Barcode>[];
      }
      final double side = math.max(source.width, source.height);
      final double scale = side < _partSide
          ? math.min(_partEnlarge, _partSide / side)
          : math.min(1, _pageSide / side);
      final int width = math.max(1, (source.width * scale).round());
      final int height = math.max(1, (source.height * scale).round());
      final ui.PictureRecorder recorder = ui.PictureRecorder();
      // White under a picture with transparency: dark codes on nothing
      // would be dark on black.
      Canvas(recorder)
        ..drawColor(const Color(0xFFFFFFFF), BlendMode.src)
        ..drawImageRect(
          image,
          source,
          Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
          Paint()..filterQuality = FilterQuality.high,
        );
      final ui.Picture picture = recorder.endRecording();
      final ui.Image enlarged = await picture.toImage(width, height);
      picture.dispose();
      final ByteData? rgba;
      try {
        rgba = await enlarged.toByteData();
      } finally {
        enlarged.dispose();
      }
      if (rgba == null) {
        return const <Barcode>[];
      }
      return await const BarcodeReader().readAllPixels(
        PixelBuffer(
          rgba.buffer.asUint8List(),
          width: width,
          height: height,
          layout: PixelLayout.rgba,
        ),
      );
    } finally {
      image.dispose();
    }
  }

  @override
  Future<OpenPdf> openPdf(Uint8List bytes, {String? password}) async {
    await (_pdfReady ??= pdfrxFlutterInitialize());
    try {
      final PdfDocument document = await PdfDocument.openData(
        bytes,
        passwordProvider: createSimplePasswordProvider(password),
        firstAttemptByEmptyPassword: password == null,
      );
      return _Pdf(document);
    } on PdfPasswordException {
      throw PdfPasswordNeeded(wrong: password != null);
    } on PdfException catch (e) {
      throw FormatException(e.message);
    }
  }
}

class _Pdf implements OpenPdf {
  _Pdf(this._document);

  final PdfDocument _document;

  @override
  int get pageCount => _document.pages.length;

  @override
  Future<PageRead> readPage(int index) async {
    final PdfPage page = _document.pages[index];
    final double scale = math.min(
      3,
      _pageSide / math.max(page.width, page.height),
    );
    final int width = math.max(1, (page.width * scale).round());
    final int height = math.max(1, (page.height * scale).round());
    final PdfImage? image = await page.render(
      width: width,
      height: height,
      fullWidth: width.toDouble(),
      fullHeight: height.toDouble(),
      backgroundColor: 0xFFFFFFFF,
    );
    if (image == null) {
      return const PageRead(codes: <Barcode>[]);
    }
    try {
      final Uint8List pixels = image.pixels;
      final List<Barcode> codes = await const BarcodeReader().readAllPixels(
        PixelBuffer(
          pixels,
          width: image.width,
          height: image.height,
          layout: PixelLayout.bgra,
        ),
      );
      final (Uint8List thumb, int tw, int th) = shrinkBgra(
        pixels,
        image.width,
        image.height,
        _thumbSide,
      );
      return PageRead(
        codes: codes,
        thumbnail: thumb,
        thumbnailWidth: tw,
        thumbnailHeight: th,
      );
    } finally {
      image.dispose();
    }
  }

  @override
  Future<void> close() => _document.dispose();
}

/// A small copy of BGRA [pixels], its longest side at most [side]: each
/// pixel is the nearest one of the original.
@visibleForTesting
(Uint8List, int, int) shrinkBgra(
  Uint8List pixels,
  int width,
  int height,
  int side,
) {
  final double scale = math.min(1, side / math.max(width, height));
  final int w = math.max(1, (width * scale).round());
  final int h = math.max(1, (height * scale).round());
  final Uint8List out = Uint8List(w * h * 4);
  for (int y = 0; y < h; y++) {
    final int sy = math.min(height - 1, (y / scale).floor());
    for (int x = 0; x < w; x++) {
      final int sx = math.min(width - 1, (x / scale).floor());
      final int from = (sy * width + sx) * 4;
      final int to = (y * w + x) * 4;
      out[to] = pixels[from];
      out[to + 1] = pixels[from + 1];
      out[to + 2] = pixels[from + 2];
      out[to + 3] = pixels[from + 3];
    }
  }
  return (out, w, h);
}

/// The app's [CodeReaders]; tests override it.
final Provider<CodeReaders> codeReadersProvider = Provider<CodeReaders>(
  (Ref ref) => const SystemCodeReaders(),
);
