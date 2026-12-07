// BarcodeStyle.toPdf on the real engine: one code and its frame as a PDF
// page, its own size or on paper; the page painted from the file and the
// code read back; the text and the shadow as images, any script.
@Tags(<String>['native'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/flutter_zxing.dart';

import 'label_sheet_files.dart';

const double _pointsPerMm = 72 / 25.4;

/// The page of [pdf], painted at 8 pixels a millimetre, and its size.
Future<(PixelBuffer, PaperSize)> _paint(PdfPages pdf) async {
  final List<double> box = pdf.mediaBoxes.single;
  final PaperSize page = PaperSize(
    box[2] / _pointsPerMm,
    box[3] / _pointsPerMm,
  );
  return (await paintPdfPage(pdf.contents.single, page, 8), page);
}

Future<List<String>> _read(PdfPages pdf) async => <String>[
  for (final Barcode b in await const BarcodeReader().readAllPixels(
    (await _paint(pdf)).$1,
  ))
    b.text,
];

List<String> _images(PdfPages pdf) => pdf.objects.values
    .where((String o) => o.contains('/Subtype/Image/'))
    .toList();

/// The images of [pdf]: each one's dictionary and its pixels, inflated.
List<(String, Uint8List)> _pixels(Uint8List pdf) {
  final String text = latin1.decode(pdf);
  return <(String, Uint8List)>[
    for (final RegExpMatch m in RegExp(
      r'\d+ 0 obj\n<<(/Type/XObject/Subtype/Image[^\n]*?)/Length (\d+)'
      r'(/Filter/FlateDecode)?>>\nstream\n',
    ).allMatches(text))
      (m[1]!, _inflate(pdf.sublist(m.end, m.end + int.parse(m[2]!)), m[3])),
  ];
}

Uint8List _inflate(Uint8List data, String? filter) =>
    filter == null ? data : Uint8List.fromList(zlib.decode(data));

/// The share of [alpha] where something is drawn.
double _covered(Uint8List alpha) =>
    alpha.where((int a) => a > 0).length / alpha.length;

/// A dark rounded square on transparency, like an app icon.
Future<Uint8List> _logoPng() async {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  Canvas(recorder).drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(0, 0, 64, 64),
      const Radius.circular(12),
    ),
    Paint()..color = const Color(0xFF0B3D91),
  );
  final ui.Image image = await recorder.endRecording().toImage(64, 64);
  final ByteData png = (await image.toByteData(
    format: ui.ImageByteFormat.png,
  ))!;
  image.dispose();
  return png.buffer.asUint8List();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(warmUpBarcodeEngine);

  test('a plain code: a page of its own, 50 mm by default', () async {
    const BarcodeStyle style = BarcodeStyle.classic;
    final PdfPages pdf = readPdf(await style.encodePdf('https://pub.dev'));
    final List<double> box = pdf.mediaBoxes.single;
    expect(box[2] / _pointsPerMm, closeTo(50, 0.01));
    expect(box[3], closeTo(box[2], 0.01));
    expect(_images(pdf), isEmpty);
    expect(await _read(pdf), <String>['https://pub.dev']);

    final PdfPages small = readPdf(
      await style.encodePdf('https://pub.dev', width: 20),
    );
    expect(small.mediaBoxes.single[2] / _pointsPerMm, closeTo(20, 0.01));
  });

  test('every preset reads back', () async {
    for (final MapEntry<String, BarcodeStyle> e
        in BarcodeStyle.presets.entries) {
      final PdfPages pdf = readPdf(await e.value.encodePdf('PDF ${e.key}'));
      expect(await _read(pdf), <String>['PDF ${e.key}'], reason: e.key);
    }
  });

  test('a card, its shadow, a title, a caption and a logo', () async {
    final Uint8List png = await _logoPng();
    final BarcodeStyle style = BarcodeStyle.lagoon.copyWith(
      logo: () => BarcodeLogo(MemoryImage(png)),
      title: () => const BarcodeCaption('Lagoon Café'),
      caption: () => const BarcodeCaption('Սկանավորեք · Сканируйте · 扫码'),
      card: () => const BarcodeCard(elevation: 0.04),
    );
    final BarcodeSymbol symbol = await style.encode('https://lagoon.example');
    final Uint8List bytes = await style.toPdf(symbol, width: 60);
    final PdfPages pdf = readPdf(bytes);
    // Every soft mask has something drawn: the shadow, the letters of the
    // title and the caption (Armenian, Cyrillic and Chinese too), the logo.
    for (final (String dict, Uint8List alpha) in _pixels(bytes)) {
      if (dict.contains('DeviceGray')) {
        expect(_covered(alpha), greaterThan(0.1), reason: dict);
      }
    }
    final String content = pdf.contents.single;
    // The card: a rounded path.
    expect(content, contains(' c\n'));
    // The shadow, the title, the caption and the logo: images with their
    // alpha as a soft mask; no text in the PDF's font.
    expect(RegExp(r'/Im\d+ Do').allMatches(content), hasLength(3));
    expect(content, contains('/Logo Do'));
    expect(_images(pdf), hasLength(8));
    expect(content, isNot(contains(' Tj ')));
    expect(await _read(pdf), <String>['https://lagoon.example']);
    // The page is the frame's own proportions, taller than the code.
    final List<double> box = pdf.mediaBoxes.single;
    expect(box[2] / _pointsPerMm, closeTo(60, 0.01));
    expect(box[3], greaterThan(box[2]));
  });

  test('the text is drawn sharp, as the PNG draws it', () async {
    const BarcodeStyle style = BarcodeStyle(
      caption: BarcodeCaption(
        'SCAN ME',
        style: TextStyle(color: Color(0xFFCC0000)),
      ),
    );
    final Uint8List bytes = await style.encodePdf('caption', width: 25.4);
    final PdfPages pdf = readPdf(bytes);
    // 600 dpi: one inch across is 600 pixels.
    final String image = _images(
      pdf,
    ).firstWhere((String o) => o.contains('/DeviceRGB'));
    expect(image, contains('/Width 600'));
    expect(await _read(pdf), <String>['caption']);
    // The letters are in the image (the test font draws them as boxes), in
    // the caption's color.
    final List<(String, Uint8List)> images = _pixels(bytes);
    final Uint8List alpha = images
        .firstWhere(((String, Uint8List) i) => i.$1.contains('DeviceGray'))
        .$2;
    expect(_covered(alpha), greaterThan(0.2));
    final Uint8List rgb = images
        .firstWhere(((String, Uint8List) i) => i.$1.contains('DeviceRGB'))
        .$2;
    final int i = alpha.indexWhere((int a) => a == 255);
    expect(
      <int>[rgb[i * 3], rgb[i * 3 + 1], rgb[i * 3 + 2]],
      <int>[0xCC, 0, 0],
    );
  });

  test('on paper: in the middle, three quarters across', () async {
    final PdfPages pdf = readPdf(
      await BarcodeStyle.soft.encodePdf('A4', paper: PaperSize.a4),
    );
    final List<double> box = pdf.mediaBoxes.single;
    expect(box[2] / _pointsPerMm, closeTo(210, 0.01));
    expect(box[3] / _pointsPerMm, closeTo(297, 0.01));
    // The frame starts an eighth of the paper's width in.
    expect(pdf.contents.single, contains(' 26.25 '));
    expect(await _read(pdf), <String>['A4']);

    final PdfPages given = readPdf(
      await BarcodeStyle.soft.encodePdf(
        'A4',
        paper: PaperSize.a4.landscape,
        width: 80,
      ),
    );
    expect(given.mediaBoxes.single[2] / _pointsPerMm, closeTo(297, 0.01));
    expect(await _read(given), <String>['A4']);
  });

  test('a barcode with its digits', () async {
    final PdfPages pdf = readPdf(
      await BarcodeStyle.classic.encodePdf(
        '5901234123457',
        writer: const BarcodeWriter(BarcodeFormat.ean13),
        width: 40,
      ),
    );
    // The 13 digits in the PDF's Courier, as the label sheet prints them.
    expect(
      RegExp(r'\(\d\) Tj ET').allMatches(pdf.contents.single),
      hasLength(13),
    );
    expect(await _read(pdf), <String>['5901234123457']);
  });

  test('errors', () async {
    const BarcodeStyle style = BarcodeStyle.classic;
    final BarcodeSymbol symbol = await style.encode('x');
    expect(() => style.toPdf(symbol, width: 0), throwsArgumentError);
    expect(() => style.toPdf(symbol, width: -5), throwsArgumentError);
    expect(
      () => style.toPdf(symbol, width: 300, paper: PaperSize.a4),
      throwsArgumentError,
    );
    const BarcodeStyle sweep = BarcodeStyle(
      gradient: SweepGradient(
        colors: <Color>[Color(0xFF000000), Color(0xFF1D3D7A)],
      ),
    );
    expect(() => sweep.toPdf(symbol), throwsUnsupportedError);
  });
}
