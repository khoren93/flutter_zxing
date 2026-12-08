import 'dart:typed_data';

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
