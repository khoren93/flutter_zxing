import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:zxscanner/data/transfer.dart';
import 'package:zxscanner/features/settings/pdf_font.dart';
import 'package:zxscanner/features/transfer/codes_pdf.dart';

import '../support/fake_code_maker.dart';
import '../support/fake_pdf_font.dart';

const TransferCode _russian = TransferCode(
  payload: 'Привет',
  format: 'qrCode',
  title: 'Склад',
  folder: 'Работа',
  note: 'Заметка',
);

const TransferCode _english = TransferCode(
  payload: 'https://pub.dev',
  format: 'qrCode',
  title: 'pub.dev',
);

/// The page contents of [pdf], inflated.
List<String> _pages(Uint8List pdf) {
  final String s = latin1.decode(pdf);
  return <String>[
    for (final Match m in RegExp(
      r'<< /Length (\d+) /Filter /FlateDecode >>\nstream\n',
    ).allMatches(s))
      latin1.decode(
        ZLibCodec().decode(pdf.sublist(m.end, m.end + int.parse(m[1]!))),
      ),
  ];
}

void main() {
  final DateTime now = DateTime.utc(2026, 12, 11);

  test('the texts a PDF of codes writes, and which need the font', () {
    expect(codesPdfTexts(<TransferCode>[_russian]), <String>[
      'Склад',
      'Привет',
      'Работа',
      'Заметка',
    ]);
    expect(codesPdfTexts(<TransferCode>[_russian], notes: false), <String>[
      'Склад',
      'Привет',
    ]);
    expect(
      needsPdfFont(codesPdfTexts(<TransferCode>[_english]), codesPdfShows),
      isFalse,
    );
    expect(needsPdfFont(<String>['Café – “€”'], codesPdfShows), isFalse);
    expect(needsPdfFont(<String>['Склад'], codesPdfShows), isTrue);
    expect(needsPdfFont(<String>['Արև'], codesPdfShows), isTrue);
    // The font has no Chinese: nothing to download for it.
    expect(needsPdfFont(<String>['日本'], codesPdfShows), isFalse);
    // Courier on label sheets has Latin-1 only; the font has the rest.
    expect(needsPdfFont(<String>['€ 5'], labelSheetShows), isTrue);
    expect(needsPdfFont(<String>['Øre'], labelSheetShows), isFalse);
  });

  test(
    'without the font, other letters print as ? in the built-in fonts',
    () async {
      final Uint8List pdf = await codesPdf(
        <TransferCode>[_russian, _english],
        FakeCodeMaker(),
        now: now,
      );
      final String s = latin1.decode(pdf);
      expect(s, isNot(contains('/F5')));
      expect(s, isNot(contains('/Type0')));
      expect(_pages(pdf).first, contains('(?????) Tj'));
    },
  );

  test('with the font, those lines are in it, embedded', () async {
    final PdfFont font = PdfFont(testPdfFont());
    final Uint8List pdf = await codesPdf(
      <TransferCode>[_russian, _english],
      FakeCodeMaker(),
      now: now,
      font: font,
    );
    final String s = latin1.decode(pdf);
    expect(s, contains('/F5 '));
    expect(s, contains('/Subtype/Type0'));
    expect(s, contains('/CIDFontType2'));
    expect(s, contains('/FontFile2'));
    expect(s, contains('/ToUnicode'));
    final String page = _pages(pdf).first;
    // The title bold, the note oblique; Latin lines stay as they were.
    expect(page, contains('2 Tr'));
    expect(page, contains('/F5 11.00 Tf'));
    expect(page, contains('${font.pdfText('Склад')} Tj ET Q'));
    expect(page, contains('1 0 0.2 1 '));
    expect(page, contains('(https://pub.dev) Tj'));
    expect(page, isNot(contains('(?????)')));
    expect(s, endsWith('%%EOF\n'));
  });

  test('with the font and only Latin text, nothing is embedded', () async {
    final Uint8List pdf = await codesPdf(
      <TransferCode>[_english],
      FakeCodeMaker(),
      now: now,
      font: PdfFont(testPdfFont()),
    );
    expect(latin1.decode(pdf), isNot(contains('/F5')));
  });
}
