import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:integration_test/integration_test.dart';
import 'package:zxscanner/features/import/import_models.dart';
import 'package:zxscanner/platform/code_readers.dart';

/// The readers of the import on a real device: the library's engine for
/// pictures and pdfrx for PDFs. The files are made here by the library, so
/// no sample files are kept.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const SystemCodeReaders readers = SystemCodeReaders();

  testWidgets('a picture is read', (WidgetTester tester) async {
    final List<Barcode> codes = await readers.readImage(
      await BarcodeStyle.classic.encodePng('LOT-42', size: 600),
    );
    expect(codes.single.text, 'LOT-42');
  });

  testWidgets('a part of a big photo is enlarged and read', (
    WidgetTester tester,
  ) async {
    const String data = 'https://pub.dev/packages/flutter_zxing';
    // A 4000 × 3000 grey photo with the code 50 px wide near its top right:
    // about 1.3 pixels a module, where the whole photo is often not read
    // (2026-12-08 on macOS: not read whole, read as a part).
    final ui.Codec codec = await ui.instantiateImageCodec(
      await BarcodeStyle.classic.encodePng(data, size: 600),
    );
    final ui.Image code = (await codec.getNextFrame()).image;
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    Canvas(recorder)
      ..drawColor(const Color(0xFF8D8679), BlendMode.src)
      ..drawImageRect(
        code,
        Rect.fromLTWH(0, 0, code.width.toDouble(), code.height.toDouble()),
        const Rect.fromLTWH(3000, 500, 50, 50),
        Paint()..filterQuality = FilterQuality.medium,
      );
    final ui.Image photo = await recorder.endRecording().toImage(4000, 3000);
    final Uint8List png = (await photo.toByteData(
      format: ui.ImageByteFormat.png,
    ))!.buffer.asUint8List();

    final List<Barcode> part = await readers.readPart(
      png,
      const Rect.fromLTRB(0.72, 0.14, 0.79, 0.2),
    );
    expect(part.map((Barcode b) => b.text), <String>[data]);
    expect(
      await readers.readPart(png, const Rect.fromLTRB(0, 0.5, 0.5, 1)),
      isEmpty,
      reason: 'a part without the code',
    );
  });

  testWidgets('every page of a PDF is drawn and read, with a small picture '
      'of it', (WidgetTester tester) async {
    final OpenPdf pdf = await readers.openPdf(
      await BarcodeStyle.classic.encodePdf(
        'https://pub.dev',
        width: 30,
        paper: PaperSize.a4,
      ),
    );
    try {
      expect(pdf.pageCount, 1);
      final PageRead page = await pdf.readPage(0);
      expect(page.codes.single.text, 'https://pub.dev');
      expect(page.thumbnail, isNotNull);
      expect(page.thumbnailWidth, lessThanOrEqualTo(240));
      expect(page.thumbnailHeight, 240);
    } finally {
      await pdf.close();
    }
  });

  testWidgets('something that is not a PDF is told', (
    WidgetTester tester,
  ) async {
    await expectLater(
      readers.openPdf(Uint8List.fromList('not a pdf'.codeUnits)),
      throwsFormatException,
    );
  });
}
