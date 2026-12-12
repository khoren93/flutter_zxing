import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/features/transfer/columns_sheet.dart';
import 'package:zxscanner/features/transfer/tables.dart';
import 'package:zxscanner/platform/code_files.dart';
import 'package:zxscanner/platform/pdf_font.dart';
import 'package:zxscanner/ui/dropdown.dart';

import '../support/app.dart';
import '../support/fake_capabilities.dart';
import '../support/fake_code_files.dart';
import '../support/fake_pdf_font.dart';

/// The grab handle Material draws when a sheet does not draw its own.
final Finder _materialHandle = find.byWidgetPredicate(
  (Widget w) => w.runtimeType.toString() == '_DragHandle',
);

String _path(ProviderContainer container) =>
    container.read(routerProvider).state.uri.path;

/// Lets the database answer, then the frames settle.
Future<void> _settle(WidgetTester tester) async {
  for (int i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// Closes the app so drift's stream timers and the snack bar run out.
Future<void> _end(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 6));
  await tester.pumpWidget(const SizedBox());
  await _settle(tester);
}

Future<void> _seed(HistoryRepository h) async {
  await h.add(
    const NewCode(
      origin: CodeOrigin.camera,
      format: 'qrCode',
      payload: 'https://pub.dev',
      kind: 'url',
      title: 'pub.dev',
      note: 'Docs',
    ),
  );
  await h.add(
    const NewCode(
      origin: CodeOrigin.camera,
      format: 'ean13',
      payload: '5901234123457',
      kind: 'product',
      title: '5901234123457',
    ),
  );
}

/// The app on Export and import, opened from Settings.
Future<ProviderContainer> _open(
  WidgetTester tester, {
  required FakeCodeFiles files,
  bool phone = true,
  bool seed = true,
  PdfFontSource? pdfFont,
}) async {
  final ProviderContainer container = await pumpApp(
    tester,
    size: phone ? phoneSize : desktopSize,
    files: files,
    capabilities: FakeCapabilities(startsOnCamera: phone),
    pdfFont: pdfFont,
  );
  if (seed) {
    await tester.runAsync(() => _seed(container.read(historyProvider)));
  }
  container.read(routerProvider).go(settingsPath);
  await _settle(tester);
  await tester.scrollUntilVisible(
    find.text('Export and import'),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(find.text('Export and import'));
  await tester.pump();
  await tester.tap(find.text('Export and import'));
  await _settle(tester);
  return container;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await _settle(tester);
}

void main() {
  testWidgets('exports an Excel table to the share sheet on a phone', (
    WidgetTester tester,
  ) async {
    final FakeCodeFiles files = FakeCodeFiles();
    final ProviderContainer container = await _open(tester, files: files);
    expect(_path(container), '/history/export');
    expect(find.text('All of History'), findsOneWidget);
    expect(find.text('2 codes'), findsOneWidget);

    await _tap(tester, find.text('Excel'));
    await _tap(tester, find.text('Export 2 codes'));
    expect(files.sent.single.$1, 'share');
    expect(files.sent.single.$2, endsWith('.xlsx'));
    final List<List<String>> rows = readXlsx(files.last!);
    expect(rows.first.take(3), <String>['Text', 'Format', 'Kind']);
    expect(rows.skip(1).map((List<String> r) => r.first), <String>[
      '5901234123457',
      'https://pub.dev',
    ]);
    expect(rows.first, contains('Note'));
    await _end(tester);
  });

  testWidgets('a PDF with Cyrillic asks for the font and embeds it', (
    WidgetTester tester,
  ) async {
    final FakeCodeFiles files = FakeCodeFiles();
    final FakePdfFontSource source = FakePdfFontSource(font: testPdfFont());
    final ProviderContainer container = await _open(
      tester,
      files: files,
      pdfFont: source,
    );
    await tester.runAsync(
      () => container
          .read(historyProvider)
          .add(
            const NewCode(
              origin: CodeOrigin.camera,
              format: 'qrCode',
              payload: 'Склад 5',
            ),
          ),
    );
    await _settle(tester);
    await _tap(tester, find.text('PDF'));
    await _tap(tester, find.textContaining(RegExp(r'^Export \d+ codes$')));
    expect(find.text('Download a font for PDFs?'), findsOneWidget);
    await tester.tap(find.text('Download').last);
    await _settle(tester);
    expect(source.downloads, 1);
    expect(files.sent.single.$2, endsWith('.pdf'));
    final String pdf = latin1.decode(files.last!);
    expect(pdf, contains('/F5 '));
    expect(pdf, contains('/Subtype/Type0'));
    await _end(tester);
  });

  testWidgets('a backup is saved on a computer, everything in it', (
    WidgetTester tester,
  ) async {
    final FakeCodeFiles files = FakeCodeFiles();
    await _open(tester, files: files, phone: false);
    await _tap(tester, find.text('Backup'));
    expect(
      find.textContaining('A backup holds everything'),
      findsOneWidget,
      reason: 'the switches give way to what a backup holds',
    );
    await _tap(tester, find.text('Export 2 codes'));
    expect(files.sent.single.$1, 'save');
    expect(files.sent.single.$2, startsWith('zxscanner-backup-'));
    final Map<String, Object?> json =
        jsonDecode(utf8.decode(files.last!)) as Map<String, Object?>;
    expect(json['type'], 'backup');
    expect(json['codes'], hasLength(2));
    expect(find.text('The file is saved'), findsOneWidget);
    await _end(tester);
  });

  testWidgets('importing an export again skips every code', (
    WidgetTester tester,
  ) async {
    final FakeCodeFiles files = FakeCodeFiles();
    await _open(tester, files: files);
    await _tap(tester, find.text('Export 2 codes'));
    files.file = PickedFile('codes.csv', files.last!);

    await tester.drag(find.byType(Scrollable).first, const Offset(0, 2000));
    await _settle(tester);
    await _tap(tester, find.text('Import'));
    expect(find.text('CSV or Excel from another scanner app'), findsOneWidget);
    await _tap(tester, find.text('Choose a file'));
    expect(find.text('No new codes'), findsOneWidget);
    expect(find.text('2 already in History'), findsOneWidget);
    await _end(tester);
  });

  testWidgets("another app's columns are matched once", (
    WidgetTester tester,
  ) async {
    final FakeCodeFiles files = FakeCodeFiles();
    final ProviderContainer container = await _open(
      tester,
      files: files,
      seed: false,
    );
    files.file = PickedFile(
      'scans.csv',
      utf8.encode(
        'Scanned at,Type,Value,Remark\n'
        '2026-12-01 10:00,QR_CODE,https://example.com,hello\n'
        '2026-12-01 11:00,EAN_13,4006381333931,\n',
      ),
    );
    await _tap(tester, find.text('Import'));
    await _tap(tester, find.text('Choose a file'));
    expect(find.byType(ColumnsSheet), findsOneWidget);
    // Its own grab handle only, not Material's over the gap above it.
    expect(_materialHandle, findsNothing);
    expect(find.text('Import 2 codes'), findsOneWidget);

    // The note is in "Remark": the guess missed it.
    final Finder note = find.descendant(
      of: find
          .ancestor(of: find.text('Note'), matching: find.byType(Row))
          .first,
      matching: find.byType(ZxDropdown<int>),
    );
    await tester.tap(note);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(CompositedTransformFollower),
        matching: find.text('Remark'),
      ),
    );
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Import 2 codes'));
    expect(find.byType(ColumnsSheet), findsNothing);
    expect(find.text('2 codes added'), findsOneWidget);
    final List<CodeRow> codes = (await tester.runAsync(
      () => container.read(historyProvider).list(),
    ))!;
    expect(codes.map((CodeRow c) => c.format), <String>['ean13', 'qrCode']);
    expect(codes.last.note, 'hello');
    expect(codes.last.origin, CodeOrigin.imported);

    // The same columns again: no sheet, nothing added twice.
    await _tap(tester, find.text('Choose a file'));
    expect(find.byType(ColumnsSheet), findsNothing);
    expect(find.text('2 already in History'), findsOneWidget);
    await _end(tester);
  });

  testWidgets('a file of another kind is refused', (WidgetTester tester) async {
    final FakeCodeFiles files = FakeCodeFiles()
      ..file = PickedFile('photo.png', utf8.encode('{"not": "ours"}'));
    await _open(tester, files: files);
    await _tap(tester, find.text('Import'));
    await _tap(tester, find.text('Choose a file'));
    expect(find.textContaining("This file can't be read"), findsOneWidget);
    await _end(tester);
  });

  testWidgets('the desktop History opens Import', (WidgetTester tester) async {
    final ProviderContainer container = await pumpApp(
      tester,
      size: desktopSize,
      capabilities: FakeCapabilities(startsOnCamera: false),
    );
    container.read(routerProvider).go(AppSection.history.path);
    await _settle(tester);
    await tester.tap(find.text('Import'));
    await _settle(tester);
    expect(_path(container), '/history/export');
    expect(find.text('Choose a file'), findsOneWidget);
    await _end(tester);
  });
}
