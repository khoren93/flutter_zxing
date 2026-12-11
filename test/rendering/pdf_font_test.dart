// PdfFont: a TrueType font read in Dart and embedded in a label sheet PDF
// for captions Courier cannot show. The font is made by tiny_font.dart;
// with ZX_PDF_FONT set to the path of a real .ttf, one more test embeds it.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/flutter_zxing.dart';
import 'package:flutter_zxing/src/rendering/label_sheet_output.dart';

import 'label_sheet_files.dart';
import 'tiny_font.dart';

/// A square symbol [n] modules across, a checkerboard.
BarcodeSymbol _square(int n) => BarcodeSymbol(
  format: BarcodeFormat.qrCode,
  width: n,
  height: n,
  modules: Uint8List.fromList(<int>[
    for (int y = 0; y < n; y++)
      for (int x = 0; x < n; x++) (x + y) % 2 ^ 1,
  ]),
  quietZone: 4,
);

/// [captions] on one page of a sheet, the captions in [font], as a PDF.
Uint8List _sheetPdf(PdfFont font, List<String?> captions) {
  const BarcodeLabelSheet sheet = BarcodeLabelSheet(columns: 2, rows: 3);
  final PdfWriter pdf = PdfWriter(font: font);
  final PdfPageResources resources = PdfPageResources(
    PdfStyleResources(pdf, null),
  );
  pdf.addPage(
    sheet.paper.width,
    sheet.paper.height,
    pdfPageContent(
      sheet,
      <BarcodeSymbol>[for (final String? _ in captions) _square(21)],
      captions,
      resources: resources,
      captionFont: pdf.captionFont,
    ),
    resources: resources.entries,
  );
  return pdf.close();
}

/// The data of stream object [number] of [pdf], inflated.
Uint8List _stream(Uint8List pdf, int number) {
  final String s = latin1.decode(pdf);
  final int at = s.indexOf('\n$number 0 obj\n');
  expect(at, greaterThan(0), reason: 'object $number');
  final int start = s.indexOf('>>\nstream\n', at) + '>>\nstream\n'.length;
  final int length = int.parse(
    RegExp(r'/Length (\d+)').firstMatch(s.substring(at, start))![1]!,
  );
  final Uint8List data = pdf.sublist(start, start + length);
  return s.substring(at, start).contains('/FlateDecode')
      ? Uint8List.fromList(ZLibCodec().decode(data))
      : data;
}

/// The TrueType checksum of the whole file: 0xB1B0AFBA when its head's
/// checkSumAdjustment is right.
int _fileChecksum(Uint8List font) {
  int sum = 0;
  final ByteData d = ByteData.sublistView(font);
  for (int i = 0; i + 4 <= font.length; i += 4) {
    sum = (sum + d.getUint32(i)) & 0xFFFFFFFF;
  }
  return sum;
}

void main() {
  final PdfFont tiny = PdfFont(tinyFont());

  group('reading', () {
    test('its name, characters and widths', () {
      expect(tiny.name, 'TinyTest-Regular');
      expect(tiny.canShow('AЖя Ան և?'), isTrue);
      expect(tiny.canShow('Ab'), isFalse);
      expect(tiny.canShow('😀'), isFalse);
      expect(
        tiny.widthOf('AЖ', 10),
        closeTo((tinyAdvance(3) + tinyAdvance(4)) / 100, 1e-9),
      );
      // A missing character is as wide as `?`.
      expect(tiny.widthOf('日', 1), tinyAdvance(2) / 1000);
    });

    test('a format 12 cmap reaches past the BMP', () {
      final PdfFont font = PdfFont(tinyFont(format12: true));
      expect(font.canShow('😀Ж'), isTrue);
      expect(font.pdfText('😀'), '<000C>');
    });

    test('glyph ids as hex, `?` for a missing character', () {
      expect(tiny.pdfText('AЖ日'), '<000300040002>');
      expect(tiny.pdfText(''), '<>');
    });

    test('what the built-in fonts show: printable Latin-1', () {
      expect(PdfFont.builtInCanShow('Café, Øre: 12 (a)'), isTrue);
      expect(PdfFont.builtInCanShow('Жук'), isFalse);
      expect(PdfFont.builtInCanShow('Արև'), isFalse);
      expect(PdfFont.builtInCanShow('€'), isFalse);
      expect(PdfFont.builtInCanShow('a\nb'), isFalse);
    });

    test('not a TrueType font: FormatException', () {
      final Uint8List otto = Uint8List.fromList(tinyFont());
      otto.setRange(0, 4, ascii.encode('OTTO'));
      expect(() => PdfFont(otto), throwsFormatException);
      expect(
        () => PdfFont(Uint8List.fromList(utf8.encode('<html></html>'))),
        throwsFormatException,
      );
      expect(() => PdfFont(Uint8List(0)), throwsFormatException);
      expect(
        () => PdfFont(Uint8List.sublistView(tinyFont(), 0, 200)),
        throwsFormatException,
      );
    });

    test('a font its licence keeps out of documents: ArgumentError', () {
      expect(() => PdfFont(tinyFont(fsType: 2)), throwsArgumentError);
      expect(PdfFont(tinyFont(fsType: 8)).name, 'TinyTest-Regular');
    });
  });

  group('in a label sheet PDF', () {
    late Uint8List bytes;
    late PdfPages pdf;
    setUpAll(() {
      bytes = _sheetPdf(tiny, <String?>['Жя', 'Ան և', 'A?日']);
      pdf = readPdf(bytes);
    });

    test('the captions in the font, F2', () {
      expect(pdf.resources.single, '/Font<</F1 3 0 R/F2 4 0 R>>');
      final String page = pdf.contents.single;
      expect(page, contains('/F2 '));
      expect(page, contains('<00040005> Tj'));
      expect(page, contains('<0006000700010008> Tj'));
      expect(page, contains('<000300020002> Tj'));
      expect(page, isNot(contains('/F1 ')));
    });

    test('a Type0 font with Identity-H, its widths and descriptor', () {
      final String type0 = pdf.objects[4]!;
      expect(type0, contains('/Subtype/Type0'));
      expect(type0, contains('/Encoding/Identity-H'));
      expect(type0, matches(RegExp(r'/BaseFont/[A-Z]{6}\+TinyTest-Regular')));
      final String cid = pdf.objects.values.singleWhere(
        (String o) => o.contains('/CIDFontType2'),
      );
      expect(cid, contains('/CIDToGIDMap/Identity'));
      expect(cid, contains('/Registry(Adobe)/Ordering(Identity)'));
      // Glyphs 0 to 8 in a run, the space and `?` among them.
      expect(
        cid,
        contains(
          '/W[0[${<int>[for (int g = 0; g <= 8; g++) tinyAdvance(g)].join(' ')}]]',
        ),
      );
      final String descriptor = pdf.objects.values.singleWhere(
        (String o) => o.contains('/Type/FontDescriptor'),
      );
      expect(descriptor, contains('/FontFile2 '));
      expect(descriptor, contains('/Ascent 800/Descent -200/CapHeight 700'));
      expect(descriptor, contains('/FontBBox[0 -200 900 800]'));
    });

    test('a ToUnicode map: the text can be copied and searched', () {
      final int number = int.parse(
        RegExp(r'/ToUnicode (\d+) 0 R').firstMatch(pdf.objects[4]!)![1]!,
      );
      final String map = latin1.decode(_stream(bytes, number));
      expect(map, contains('begincmap'));
      expect(map, contains('<0004><0416>'));
      expect(map, contains('<0005><044F>'));
      expect(map, contains('<0006><0531>'));
      expect(map, contains('<0008><0587>'));
      expect(map, contains('<0002><003F>'));
    });

    test('the font file: the glyphs used and their parts only', () {
      final String descriptor = pdf.objects.values.singleWhere(
        (String o) => o.contains('/Type/FontDescriptor'),
      );
      final int number = int.parse(
        RegExp(r'/FontFile2 (\d+) 0 R').firstMatch(descriptor)![1]!,
      );
      final Uint8List file = _stream(bytes, number);
      expect(pdf.objects[number], contains('/Length1 ${file.length}'));
      expect(_fileChecksum(file), 0xB1B0AFBA);
      final List<int> lengths = glyphLengths(file);
      expect(lengths, hasLength(tinyGlyphCount));
      // Used: .notdef, `?`, A, Ж, я, Ա, ն, և and the two glyphs և is
      // made of (9 and B); the space has no outline.
      for (final int g in <int>[0, 2, 3, 4, 5, 6, 7, 8, 9, 10]) {
        expect(lengths[g], greaterThan(0), reason: 'glyph $g');
      }
      expect(lengths[1], 0);
      expect(lengths[11], 0, reason: 'Z is not used');
      expect(lengths[12], 0);
      expect(file.length, lessThan(tinyFont().length));
      // Still a font: the same characters and widths.
      final PdfFont again = PdfFont(file);
      expect(again.name, 'TinyTest-Regular');
      expect(again.canShow('AЖ'), isTrue);
      expect(again.widthOf('AЖ', 1), tiny.widthOf('AЖ', 1));
      expect(fontTables(file).keys, isNot(contains('GSUB')));
    });

    test('a long caption gets smaller to fit across the label', () {
      final String page = readPdf(
        _sheetPdf(tiny, <String?>['Ж' * 80, 'Ж']),
      ).contents.single;
      final List<double> sizes = <double>[
        for (final Match m in RegExp(r'/F2 ([\d.]+) Tf').allMatches(page))
          double.parse(m[1]!),
      ];
      expect(sizes, hasLength(2));
      expect(sizes[1], 3); // the sheet's caption size
      const BarcodeLabelSheet sheet = BarcodeLabelSheet(columns: 2, rows: 3);
      final double across = sheet.labelSize.width - 2 * sheet.padding;
      expect(sizes[0], lessThan(3));
      expect(tiny.widthOf('Ж' * 80, sizes[0]), closeTo(across, 0.05));
    });

    test('without a font: Courier and `?`, as before', () {
      const BarcodeLabelSheet sheet = BarcodeLabelSheet(columns: 2, rows: 3);
      final PdfWriter writer = PdfWriter();
      expect(writer.captionFont, isNull);
      writer.addPage(
        sheet.paper.width,
        sheet.paper.height,
        pdfPageContent(sheet, <BarcodeSymbol>[_square(21)], <String?>['Жя']),
      );
      final PdfPages plain = readPdf(writer.close());
      expect(plain.resources.single, '/Font<</F1 3 0 R>>');
      expect(plain.contents.single, contains('(??) Tj'));
      expect(plain.objects.keys, <int>[1, 2, 3, 4, 5]);
    });
  });

  final String? path = Platform.environment['ZX_PDF_FONT'];
  test('a real font: Latin, Cyrillic and Armenian captions', () {
    final PdfFont font = PdfFont(File(path!).readAsBytesSync());
    expect(font.canShow('Barcode Штрихкод Շտրիխկոդ'), isTrue);
    final Uint8List bytes = _sheetPdf(font, <String?>[
      'Barcode',
      'Штрихкод',
      'Շտրիխկոդ',
    ]);
    final PdfPages pdf = readPdf(bytes);
    expect(pdf.objects[4], contains('/Subtype/Type0'));
    expect(bytes.length, lessThan(40000));
    final String? out = Platform.environment['ZX_PDF_FONT_OUT'];
    if (out != null) {
      File(out).writeAsBytesSync(bytes);
    }
  }, skip: path == null ? 'Set ZX_PDF_FONT to the path of a .ttf' : false);
}
