import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/features/create/labels/label_batch.dart';
import 'package:zxscanner/features/create/labels/label_sheet_page.dart';
import 'package:zxscanner/features/create/labels/many_codes_page.dart';
import 'package:zxscanner/features/create/labels/paper_page.dart';
import 'package:zxscanner/platform/code_files.dart';
import 'package:zxscanner/ui/buttons.dart';

import '../../support/app.dart';
import '../../support/fake_code_files.dart';
import '../../support/fake_code_maker.dart';
import '../../support/fake_pdf_font.dart';
import 'create_page_test.dart' show open, path, type;

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> _tapLabel(WidgetTester tester, String label) =>
    _tap(tester, find.bySemanticsLabel(label).last);

Future<void> _tapText(WidgetTester tester, String text) =>
    _tap(tester, find.text(text).last);

/// Lets the database answer, then closes the app so drift's stream timers
/// and the snack bar run out.
Future<void> _end(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 6));
  await tester.pumpWidget(const SizedBox());
  for (int i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }
}

String _pdf(FakeCodeFiles files) => utf8.decode(files.last!);

void main() {
  // A device in Britain: the usual paper is A4 (Letter in the US).
  setUp(() {
    TestWidgetsFlutterBinding.instance.platformDispatcher
      ..localeTestValue = const Locale('en', 'GB')
      ..localesTestValue = const <Locale>[Locale('en', 'GB')];
  });
  tearDown(() {
    TestWidgetsFlutterBinding.instance.platformDispatcher
      ..clearLocaleTestValue()
      ..clearLocalesTestValue();
  });

  testWidgets('numbered codes print on the usual paper from Create', (
    WidgetTester tester,
  ) async {
    final FakeCodeMaker maker = FakeCodeMaker();
    final FakeCodeFiles files = FakeCodeFiles();
    final ProviderContainer c = await pumpApp(
      tester,
      maker: maker,
      files: files,
    );
    await open(tester, c, AppSection.create.path);
    await _tapText(tester, 'Numbered, a list or a CSV');
    expect(path(c), createManyPath);
    expect(find.byType(ManyCodesPage), findsOneWidget);
    expect(find.text('AA000001'), findsOneWidget);
    expect(find.text('All 1,000 fit'), findsOneWidget);
    expect(
      find.text('AA000001 · AA000002 · AA000003 … AA001000'),
      findsOneWidget,
    );

    await type(
      tester,
      find.byKey(const ValueKey<String>('labels-count')),
      '50',
    );
    expect(find.text('All 50 fit'), findsOneWidget);

    await _tapLabel(tester, 'Label sheet');
    expect(path(c), labelSheetPath);
    expect(find.text('Avery L7160'), findsOneWidget);
    expect(find.text('Page 1 of 3'), findsOneWidget);
    await _tapLabel(tester, 'Next page');
    expect(find.text('Page 2 of 3'), findsOneWidget);

    await _tapText(tester, 'PDF · 3 pages');
    expect(files.sent.last, ('share', 'labels-l7160.pdf'));
    expect(_pdf(files), startsWith('%PDF labels 3x7 AA000001,'));
    final (BarcodeLabelSheet sheet, List<String> items) = maker.sheets.last;
    expect(items, hasLength(50));
    expect(sheet.paper, PaperSize.a4);
    expect(sheet.labelSize.width, closeTo(63.5, 0.01));
    expect(sheet.caption, isTrue);

    await _tapLabel(tester, 'Print');
    expect(files.sent.last, ('print', 'labels-l7160.pdf'));
    await _end(tester);
  });

  testWidgets('a label sheet from a CSV prints on paper from the catalogue', (
    WidgetTester tester,
  ) async {
    final FakeCodeMaker maker = FakeCodeMaker()..refused.add('AB-1');
    final FakeCodeFiles files = FakeCodeFiles()
      ..file = PickedFile(
        'inventory.csv',
        Uint8List.fromList(
          utf8.encode(
            'Name;GTIN;Price\n'
            'Sparkling water;4601234000017;0.89\n'
            'Highlighter;4601234000024;1.49\n'
            'Gift card;AB-1;10.00\n',
          ),
        ),
      );
    final ProviderContainer c = await pumpApp(
      tester,
      maker: maker,
      files: files,
    );
    await open(tester, c, createManyPath);
    await _tapText(tester, 'CSV');
    await _tapText(tester, 'Choose a CSV file');
    expect(find.text('inventory.csv'), findsOneWidget);
    expect(find.text('4 rows · separated by ;'), findsOneWidget);
    // The column of codes is found by its name; the bad row is marked.
    expect(find.text('Row 4, “AB-1”: does not fit'), findsOneWidget);
    await _tapLabel(tester, 'Label sheet');
    expect(path(c), createManyPath);

    await _tapText(tester, 'Leave out 1 code');
    expect(find.byKey(const ValueKey<String>('labels-issue')), findsNothing);
    await _tapLabel(tester, 'Label sheet');
    expect(find.text('PDF · 1 page'), findsOneWidget);

    // Letter paper from the catalogue, found by its number.
    await _tap(tester, find.text('Change'));
    expect(path(c), labelPaperPath);
    expect(find.byType(PaperPage), findsOneWidget);
    await tester.enterText(find.byType(EditableText), '5160');
    await tester.pumpAndSettle();
    expect(find.text('1 FOUND'), findsOneWidget);
    await _tapText(tester, 'Avery 5160');
    expect(path(c), labelSheetPath);
    expect(find.text('Avery 5160'), findsOneWidget);

    await _tapLabel(tester, 'Print');
    expect(files.sent.last, ('print', 'labels-5160.pdf'));
    final (BarcodeLabelSheet sheet, List<String> items) = maker.sheets.last;
    expect(items, <String>['4601234000017', '4601234000024']);
    expect(sheet.paper, PaperSize.letter);
    expect(sheet.columns, 3);
    expect(sheet.rows, 10);
    expect(_pdf(files), '%PDF labels 3x10 4601234000017,4601234000024');

    // The paper stays picked and is first in Used before.
    expect(c.read(paperChoiceProvider).selected, 'averyUs-5160');
    await _tap(tester, find.text('Change'));
    expect(find.text('USED BEFORE'), findsOneWidget);
    await _end(tester);
  });

  testWidgets('a list with a repeated code makes one label for it', (
    WidgetTester tester,
  ) async {
    final FakeCodeMaker maker = FakeCodeMaker();
    final FakeCodeFiles files = FakeCodeFiles();
    final ProviderContainer c = await pumpApp(
      tester,
      maker: maker,
      files: files,
    );
    await open(tester, c, createManyPath);
    await _tapText(tester, 'List');
    await type(
      tester,
      find.byKey(const ValueKey<String>('labels-list')),
      'SHELF-A-01\nSHELF-A-02\n\nSHELF-A-01\n',
    );
    expect(find.text('3 codes · 1 empty line left out'), findsOneWidget);
    expect(find.text('SHELF-A-01 is there twice'), findsOneWidget);
    await _tapText(tester, 'One label');
    expect(find.text('2 codes · 1 empty line left out'), findsOneWidget);
    expect(find.text('SHELF-A-01 is there twice'), findsNothing);

    // Without text under the codes, and in columns.
    await _tapLabel(tester, 'Text under each code');
    await _tapLabel(tester, 'Label sheet');
    expect(find.byType(LabelSheetPreview), findsOneWidget);
    await _tapText(tester, 'Columns');
    await _tapText(tester, 'PDF · 1 page');
    final (BarcodeLabelSheet sheet, List<String> items) = maker.sheets.last;
    expect(items, <String>['SHELF-A-01', 'SHELF-A-02']);
    expect(sheet.caption, isFalse);
    expect(sheet.order, LabelOrder.columns);
    await _end(tester);
  });

  testWidgets('a used sheet starts at a later label', (
    WidgetTester tester,
  ) async {
    final FakeCodeMaker maker = FakeCodeMaker();
    final ProviderContainer c = await pumpApp(tester, maker: maker);
    c
        .read(labelBatchProvider.notifier)
        .set(
          LabelBatch(items: <String>[for (int i = 1; i <= 18; i++) 'BOX-$i']),
        );
    await open(tester, c, labelSheetPath);
    final Finder stepper = find.byKey(
      const ValueKey<String>('labels-start-at'),
    );
    final Finder buttons = find.descendant(
      of: stepper,
      matching: find.byType(ZxIconButton),
    );
    expect(find.text('Start at label'), findsOneWidget);
    expect(
      find.text('Skips labels already used on this sheet'),
      findsOneWidget,
    );
    expect(
      tester.widget<ZxIconButton>(buttons.first).onPressed,
      isNull,
      reason: 'label 1 is the first',
    );
    expect(find.byKey(const ValueKey<String>('labels-used')), findsNothing);
    expect(find.text('PDF · 1 page'), findsOneWidget);

    // L7160 holds 21: 4 used leave 17 on the first page.
    for (int i = 0; i < 4; i++) {
      await _tap(tester, buttons.last);
    }
    expect(
      find.descendant(of: stepper, matching: find.text('5')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey<String>('labels-used')), findsNWidgets(4));
    await _tapText(tester, 'PDF · 2 pages');
    final (BarcodeLabelSheet sheet, List<String> items) = maker.sheets.last;
    expect(sheet.startAt, 5);
    expect(items, hasLength(18));
    await _end(tester);
  });

  testWidgets('Cyrillic captions ask for the PDF font, then use it', (
    WidgetTester tester,
  ) async {
    final FakeCodeMaker maker = FakeCodeMaker();
    final FakeCodeFiles files = FakeCodeFiles();
    final FakePdfFontSource source = FakePdfFontSource(font: testPdfFont());
    final ProviderContainer c = await pumpApp(
      tester,
      maker: maker,
      files: files,
      pdfFont: source,
    );
    c
        .read(labelBatchProvider.notifier)
        .set(const LabelBatch(items: <String>['Склад-1', 'Склад-2']));
    await open(tester, c, labelSheetPath);

    // Not now: the PDF is made as before, with ? for those letters.
    await _tapText(tester, 'PDF · 1 page');
    expect(find.text('Download a font for PDFs?'), findsOneWidget);
    await _tapText(tester, 'Not now');
    expect(source.downloads, 0);
    expect(maker.sheetFonts.last, isNull);
    expect(files.sent.last, ('share', 'labels-l7160.pdf'));

    await _tapText(tester, 'PDF · 1 page');
    await _tapText(tester, 'Download');
    expect(source.downloads, 1);
    expect(maker.sheetFonts.last, isNotNull);

    // Downloaded once: no question next time.
    await _tapLabel(tester, 'Print');
    expect(find.text('Download a font for PDFs?'), findsNothing);
    expect(source.downloads, 1);
    expect(maker.sheetFonts, hasLength(3));
    expect(maker.sheetFonts.last, isNotNull);
    await _end(tester);
  });

  testWidgets('Latin captions never ask for the PDF font', (
    WidgetTester tester,
  ) async {
    final FakeCodeMaker maker = FakeCodeMaker();
    final ProviderContainer c = await pumpApp(tester, maker: maker);
    c
        .read(labelBatchProvider.notifier)
        .set(const LabelBatch(items: <String>['Café-1', 'Øre-2']));
    await open(tester, c, labelSheetPath);
    await _tapText(tester, 'PDF · 1 page');
    expect(find.text('Download a font for PDFs?'), findsNothing);
    expect(maker.sheetFonts.single, isNull);
    await _end(tester);
  });

  testWidgets('own paper is measured, checked, saved and picked', (
    WidgetTester tester,
  ) async {
    final FakeCodeMaker maker = FakeCodeMaker();
    final ProviderContainer c = await pumpApp(tester, maker: maker);
    c
        .read(labelBatchProvider.notifier)
        .set(const LabelBatch(items: <String>['A1', 'A2']));
    await open(tester, c, labelPaperPath);
    await tester.dragUntilVisible(
      find.text('My own paper'),
      find.byType(ListView).last,
      const Offset(0, -300),
    );
    await _tapText(tester, 'My own paper');
    expect(find.byType(CustomPaperPage), findsOneWidget);
    expect(find.textContaining('Fits A4: 210 × 296 mm'), findsOneWidget);

    await type(tester, find.byKey(const ValueKey<String>('paper-width')), '72');
    expect(find.textContaining('Too big for A4'), findsOneWidget);
    await type(tester, find.byKey(const ValueKey<String>('paper-width')), '70');
    await type(
      tester,
      find.byKey(const ValueKey<String>('paper-name')),
      'Shelf labels',
    );
    await _tapText(tester, 'Save paper');
    expect(path(c), labelSheetPath);
    expect(find.text('Shelf labels'), findsOneWidget);
    expect(c.read(paperChoiceProvider).mine.single.code, 'Shelf labels');

    await _tap(tester, find.text('Change'));
    await _tapText(tester, 'Mine');
    expect(find.text('Shelf labels'), findsWidgets);
    await _end(tester);
  });

  testWidgets('a pattern without a number cannot go on a sheet', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    await open(tester, c, createManyPath);
    await type(
      tester,
      find.byKey(const ValueKey<String>('labels-pattern')),
      'BOX',
    );
    expect(
      find.text('Put {n} or {n:6} once where the number goes'),
      findsOneWidget,
    );
    await _tapLabel(tester, 'Label sheet');
    expect(path(c), createManyPath);
    await _end(tester);
  });

  testWidgets('the sheet without codes sends back to Many codes', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    await open(tester, c, labelSheetPath);
    expect(find.textContaining('There are no codes'), findsOneWidget);
    await _tapText(tester, 'Many codes');
    expect(path(c), createManyPath);
    await _end(tester);
  });
}
