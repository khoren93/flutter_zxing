import 'dart:ui' show Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:material_ui/material_ui.dart' hide Rect;
import 'package:zxscanner/features/create/labels/label_batch.dart';
import 'package:zxscanner/features/create/labels/label_papers.dart';
import 'package:zxscanner/features/create/labels/label_sheet_page.dart';

import '../../support/fake_code_maker.dart';

LabelPaper _paper(String id) => paperById(id)!;

/// Whether a page in English sees Letter on a device of [locales].
Future<bool> _letterOn(WidgetTester tester, List<Locale> locales) async {
  tester.platformDispatcher
    ..localeTestValue = locales.first
    ..localesTestValue = locales;
  addTearDown(tester.platformDispatcher.clearLocaleTestValue);
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  bool? letter;
  await tester.pumpWidget(
    Localizations(
      locale: const Locale('en'),
      delegates: const <LocalizationsDelegate<Object?>>[
        DefaultWidgetsLocalizations.delegate,
      ],
      child: Builder(
        builder: (BuildContext context) {
          letter = usesLetter(context);
          return const SizedBox();
        },
      ),
    ),
  );
  return letter!;
}

void main() {
  testWidgets('the paper follows the device region, not the language', (
    WidgetTester tester,
  ) async {
    expect(await _letterOn(tester, const <Locale>[Locale('en', 'US')]), isTrue);
    expect(await _letterOn(tester, const <Locale>[Locale('ru', 'CA')]), isTrue);
    expect(
      await _letterOn(tester, const <Locale>[Locale('en', 'GB')]),
      isFalse,
    );
    expect(await _letterOn(tester, const <Locale>[Locale('hy')]), isFalse);
  });

  group('catalogue', () {
    test('ids are unique and every sheet fits its page', () {
      final Set<String> ids = <String>{};
      for (final LabelPaper p in paperCatalogue) {
        expect(ids.add(p.id), isTrue, reason: p.id);
        expect(p.fits, isTrue, reason: p.id);
      }
    });

    test('the sheet of every paper has the labels of the box', () {
      for (final LabelPaper p in paperCatalogue) {
        final BarcodeLabelSheet sheet = p.sheet();
        expect(
          sheet.labelSize.width,
          closeTo(p.labelWidth, 0.02),
          reason: p.id,
        );
        expect(
          sheet.labelSize.height,
          closeTo(p.labelHeight, 0.02),
          reason: p.id,
        );
        expect(sheet.labelsPerPage, p.labelsPerSheet);
        expect(sheet.paper, p.paper);
      }
    });

    test('Avery L7160: 21 labels with the published margins', () {
      final LabelPaper p = _paper('avery-l7160');
      expect(p.name, 'Avery L7160');
      expect(p.labelsPerSheet, 21);
      expect(p.left, closeTo(7.21, 0.01));
      expect(p.top, closeTo(15.15, 0.01));
      expect(p.right, closeTo(7.21, 0.01));
      expect(p.bottom, closeTo(15.15, 0.01));
      final BarcodeLabelSheet sheet = p.sheet();
      // The fifth label: the second column of the second row.
      final Rect r = sheet.labelRect(4);
      expect(r.left, closeTo(7.21 + 63.5 + 2.54, 0.01));
      expect(r.top, closeTo(15.15 + 38.1, 0.01));
    });

    test('Avery 5160 on Letter: 30 labels, half an inch from the top', () {
      final LabelPaper p = _paper('averyUs-5160');
      expect(p.paper, PaperSize.letter);
      expect(isLetter(p.paper), isTrue);
      expect(p.labelsPerSheet, 30);
      expect(p.labelWidth, closeTo(66.675, 0.001));
      expect(p.top, closeTo(12.7, 0.01));
      expect(p.left, closeTo(4.76, 0.01));
      expect(p.columnGap, closeTo(3.175, 0.001));
    });

    test('Avery Zweckform 3474 fills the width of A4', () {
      final LabelPaper p = _paper('zweckform-3474');
      expect(p.left, 0);
      expect(p.top, closeTo(0.5, 0.001));
      expect(p.labelsWidth, 210);
    });

    test('is searched by the number on the box', () {
      List<String> search(String q) => <String>[
        for (final LabelPaper p in paperCatalogue)
          if (p.matches(q)) p.id,
      ];
      expect(search('L7160'), <String>['avery-l7160']);
      expect(search('j 8160'), <String>['avery-l7160']);
      expect(search('5160'), contains('averyUs-5160'));
      expect(search('8160'), contains('averyUs-5160'));
      expect(search('4360'), <String>['herma-4360']);
      expect(search('4453'), <String>['herma-4360']);
      expect(search('herma'), hasLength(4));
    });

    test('is filtered by maker and page size; a search spans sizes', () {
      List<LabelPaper> f(PaperFilter filter, String q, PaperSize size) =>
          filterPapers(paperCatalogue, filter: filter, query: q, size: size);
      expect(
        f(
          PaperFilter.all,
          '',
          PaperSize.a4,
        ).every((LabelPaper p) => p.paper == PaperSize.a4),
        isTrue,
      );
      expect(f(PaperFilter.averyUs, '', PaperSize.a4), isEmpty);
      expect(f(PaperFilter.averyUs, '', PaperSize.letter), isNotEmpty);
      expect(
        f(PaperFilter.avery, '', PaperSize.a4).map((LabelPaper p) => p.maker),
        everyElement(
          isIn(<PaperMaker>[PaperMaker.avery, PaperMaker.zweckform]),
        ),
      );
      expect(f(PaperFilter.all, '5160', PaperSize.a4), hasLength(1));
      expect(f(PaperFilter.mine, '', PaperSize.a4), isEmpty);
    });

    test('own paper: fits, margins and JSON', () {
      const LabelPaper mine = LabelPaper(
        id: 'mine-1',
        maker: PaperMaker.mine,
        code: 'Shelf labels',
        paper: PaperSize.a4,
        columns: 3,
        rows: 8,
        labelWidth: 70,
        labelHeight: 37,
        left: 0,
        top: 0.5,
      );
      expect(mine.name, 'Shelf labels');
      expect(mine.fits, isTrue);
      expect(mine.bottom, closeTo(0.5, 0.001));
      expect(LabelPaper.fromJson(mine.toJson()), mine);
      expect(LabelPaper.fromJson('nothing'), isNull);
      // A size that is not a number is no paper, not an error.
      expect(
        LabelPaper.fromJson(<String, Object?>{
          ...mine.toJson(),
          'paperWidth': '210',
        }),
        isNull,
      );

      final LabelPaper wide = LabelPaper.fromJson(<String, Object?>{
        ...mine.toJson(),
        'labelWidth': 72,
      })!;
      expect(wide.fits, isFalse);
      expect(wide.right, closeTo(-6, 0.001));
    });
  });

  group('numbering', () {
    test('makes padded numbers around the text', () {
      final SerialItems items = numbering(
        pattern: 'AA{n:6}',
        start: '1',
        step: '1',
        count: '1000',
      ).items!;
      expect(items.length, 1000);
      expect(items.first, 'AA000001');
      expect(items.last, 'AA001000');
    });

    test('counts down and adds check digits', () {
      final SerialItems down = numbering(
        pattern: 'B-{n}',
        start: '10',
        step: '-5',
        count: '3',
      ).items!;
      expect(down, <String>['B-10', 'B-5', 'B-0']);
      final SerialItems gtin = numbering(
        pattern: '40063813339{n:1}',
        start: '3',
        step: '1',
        count: '1',
        checkDigit: BatchCheckDigit.gs1,
      ).items!;
      expect(gtin.single, '4006381333931');
    });

    test('says which field is wrong', () {
      NumberingProblem? problem(
        String pattern, {
        String start = '1',
        String step = '1',
        String count = '10',
        BatchCheckDigit check = BatchCheckDigit.none,
      }) => numbering(
        pattern: pattern,
        start: start,
        step: step,
        count: count,
        checkDigit: check,
      ).problem;
      expect(problem('AA'), NumberingProblem.pattern);
      expect(problem('{n}{n}'), NumberingProblem.pattern);
      expect(problem('{n}', start: '-1'), NumberingProblem.start);
      expect(problem('{n}', start: 'x'), NumberingProblem.start);
      expect(problem('{n}', step: '0'), NumberingProblem.step);
      expect(problem('{n}', count: '0'), NumberingProblem.count);
      expect(problem('{n}', count: '100001'), NumberingProblem.tooMany);
      expect(
        problem('{n}', start: '3', step: '-2', count: '5'),
        NumberingProblem.count,
      );
      expect(
        problem('AB{n}', check: BatchCheckDigit.luhn),
        NumberingProblem.checkDigit,
      );
      expect(problem('{n:4}'), isNull);
    });
  });

  group('list', () {
    test('trims lines, leaves out empty ones and finds repeats', () {
      final ListBatch b = ListBatch.of(
        ' SHELF-A-01 \nSHELF-A-02\n\n  \nSHELF-A-01\nSHELF-B-01\n',
      );
      expect(b.items, <String>[
        'SHELF-A-01',
        'SHELF-A-02',
        'SHELF-A-01',
        'SHELF-B-01',
      ]);
      expect(b.emptyLines, 2);
      expect(b.repeated, 'SHELF-A-01');
      expect(b.repeats, 1);
    });

    test('one label for a repeated code', () {
      final ListBatch b = ListBatch.of('A\r\nB\rA', unique: true);
      expect(b.items, <String>['A', 'B']);
      expect(ListBatch.of('').items, isEmpty);
      expect(ListBatch.of('').emptyLines, 0);
    });
  });

  group('CSV', () {
    const String excel =
        '﻿Name;GTIN;Price\n'
        '"Tea; green";4601234000017;0,89\r\n'
        'Highlighter;;1,49\n'
        'Gift card;AB-1;10,00\n';

    test('reads the separator Excel used and the cells in quotes', () {
      final CsvBatch csv = CsvBatch.parse('inventory.csv', excel);
      expect(csv.separator, ';');
      expect(csv.rows, hasLength(4));
      expect(csv.rows[1].first, 'Tea; green');
      expect(csv.columns, 3);
      expect(csv.columnNames(header: true), <String>['Name', 'GTIN', 'Price']);
      expect(csv.columnNames(header: false), <String>['1', '2', '3']);
    });

    test('guesses the column of codes', () {
      final CsvBatch csv = CsvBatch.parse('a.csv', excel);
      expect(csv.guessColumn(header: true), 1);
      final CsvBatch plain = CsvBatch.parse('b.csv', 'x,y\nmilk,4006381333931');
      expect(plain.guessColumn(header: true), 1);
      expect(CsvBatch.parse('c.csv', 'a\tb\n1\t2').separator, '\t');
      expect(csvSeparator('just one'), ',');
    });

    test('gives the codes of a column with their rows', () {
      final CsvBatch csv = CsvBatch.parse('a.csv', excel);
      expect(csv.items(column: 1, header: true), <({int row, String item})>[
        (row: 2, item: '4601234000017'),
        (row: 4, item: 'AB-1'),
      ]);
      expect(
        csv
            .items(column: 0, header: false)
            .map((({int row, String item}) r) => r.item),
        <String>['Name', 'Tea; green', 'Highlighter', 'Gift card'],
      );
      expect(csv.items(column: 5, header: true), isEmpty);
    });
  });

  test('finds every code that does not fit', () async {
    final FakeCodeMaker maker = FakeCodeMaker()
      ..refused.addAll(<String>{'b', 'd'});
    final List<BarcodeItemIssue> issues = await itemIssues(
      maker,
      const BarcodeWriter(BarcodeFormat.ean13),
      <String>['a', 'b', 'c', 'd', 'b'],
    );
    expect(issues.map((BarcodeItemIssue i) => i.index), <int>[1, 3, 4]);
    expect(issues.map((BarcodeItemIssue i) => i.item), <String>['b', 'd', 'b']);
    expect(
      await itemIssues(
        maker,
        const BarcodeWriter(BarcodeFormat.qrCode),
        <String>['a'],
      ),
      isEmpty,
    );
  });

  test('paper choice: the usual paper, used before, kept as JSON', () {
    final PaperChoiceNotifier n = PaperChoiceNotifier();
    const PaperChoice none = PaperChoice();
    expect(none.paper(letter: false).id, 'avery-l7160');
    expect(none.paper(letter: true).id, 'averyUs-5160');
    final PaperChoice choice = PaperChoice(
      selected: 'herma-4360',
      recent: const <String>['herma-4360', 'avery-l7160'],
      mine: <LabelPaper>[
        LabelPaper.fromJson(<String, Object?>{
          'id': 'mine-1',
          'name': 'Mine',
          'paperWidth': 210,
          'paperHeight': 297,
          'columns': 2,
          'rows': 2,
          'labelWidth': 100,
          'labelHeight': 140,
        })!,
      ],
    );
    final PaperChoice back = n.decode(n.encode(choice));
    expect(back.selected, 'herma-4360');
    expect(back.recent, choice.recent);
    expect(back.mine.single, choice.mine.single);
    expect(back.paper(letter: true).id, 'herma-4360');
  });
}
