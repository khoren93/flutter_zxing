import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/features/create/code_design.dart';
import 'package:zxscanner/features/create/create_form_page.dart';
import 'package:zxscanner/features/create/export_sheet.dart';

import '../../support/app.dart';
import '../../support/fake_capabilities.dart';
import '../../support/fake_code_files.dart';
import '../../support/fake_code_maker.dart';
import 'create_page_test.dart' show field, open, rows, type;

Future<void> fillWifi(WidgetTester tester) async {
  await type(tester, field('wifi', 'ssid'), 'Studio 5G');
  await type(tester, field('wifi', 'password'), 'lagoon-guest-24');
}

Future<void> tapLabel(WidgetTester tester, String label) async {
  final Finder f = find.bySemanticsLabel(label).last;
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void setDesign(WidgetTester tester, CodeDesign design) => tester
    .state<CreateFormPageState>(find.byType(CreateFormPage))
    .setDesign(design);

void main() {
  testWidgets('a code that reads goes straight to export, saved once', (
    WidgetTester tester,
  ) async {
    final FakeCodeFiles files = FakeCodeFiles();
    final ProviderContainer c = await pumpApp(tester, files: files);
    await open(tester, c, createFormPath('wifi'));
    await fillWifi(tester);

    await tapLabel(tester, 'Export');
    expect(find.byType(CheckSheet), findsNothing);
    expect(find.byType(ExportSheet), findsOneWidget);
    expect(find.textContaining('Reads back · contrast 1'), findsOneWidget);
    expect((await rows(c)).single.title, 'Studio 5G');

    await tapLabel(tester, 'Share');
    expect(files.sent.last, ('share', 'studio-5g-wifi.png'));
    expect(utf8.decode(files.last!), contains('Studio 5G'));

    await tapLabel(tester, 'SVG');
    await tapLabel(tester, 'Files');
    expect(files.sent.last, ('save', 'studio-5g-wifi.svg'));
    expect(utf8.decode(files.last!), startsWith('<svg>'));
    expect(find.text('File saved'), findsOneWidget);

    await tapLabel(tester, 'PDF');
    await type(
      tester,
      find.byKey(const ValueKey<String>('create-export-name')),
      'guest-wifi',
    );
    await tapLabel(tester, 'Print');
    expect(files.sent.last, ('print', 'guest-wifi.pdf'));
    expect(utf8.decode(files.last!), startsWith('%PDF'));

    await tapLabel(tester, 'Close');
    await tapLabel(tester, 'Export');
    expect(find.byType(ExportSheet), findsOneWidget);
    expect(await rows(c), hasLength(1));
  });

  testWidgets('a PDF on paper can fill the page with copies', (
    WidgetTester tester,
  ) async {
    final FakeCodeFiles files = FakeCodeFiles();
    final FakeCodeMaker maker = FakeCodeMaker();
    final ProviderContainer c = await pumpApp(
      tester,
      files: files,
      maker: maker,
    );
    await open(tester, c, createFormPath('wifi'));
    await fillWifi(tester);
    await tapLabel(tester, 'Export');
    await tapLabel(tester, 'PDF');
    expect(find.text('Fill the page'), findsNothing, reason: 'no paper yet');

    await tapLabel(tester, 'Paper');
    await tester.tap(find.text('A4 · 210 × 297 mm').last);
    await tester.pumpAndSettle();
    await tapLabel(tester, 'Fill the page');
    await tapLabel(tester, 'Print');
    final (BarcodeLabelSheet sheet, List<String> items) = maker.sheets.single;
    // 5 cm codes 5 mm apart inside 1 cm margins: 3 across; the fake's
    // codes carry their text under them, which makes them 7.6 cm high: 3
    // down.
    expect((sheet.columns, sheet.rows), (3, 3));
    expect(sheet.paper, PaperSize.a4);
    expect(sheet.caption, isFalse);
    expect(sheet.codeSize, closeTo(76.1, 0.1));
    expect(items, hasLength(9));
    expect(items.toSet(), <String>{
      'WIFI:T:WPA;S:Studio 5G;P:lagoon-guest-24;;',
    });
    expect(files.sent.last, ('print', 'studio-5g-wifi.pdf'));
    expect(utf8.decode(files.last!), startsWith('%PDF labels 3x3'));

    await tapLabel(tester, 'One');
    await tapLabel(tester, 'Print');
    expect(maker.sheets, hasLength(1));
    expect(utf8.decode(files.last!), startsWith('%PDF WIFI'));
  });

  testWidgets('without a photo library the image goes to Files', (
    WidgetTester tester,
  ) async {
    final FakeCodeFiles files = FakeCodeFiles();
    final ProviderContainer c = await pumpApp(
      tester,
      files: files,
      capabilities: FakeCapabilities(canPickPhotos: false),
    );
    await open(tester, c, createFormPath('text'));
    await type(tester, field('text', 'text'), 'Hello');
    await tapLabel(tester, 'Export');
    expect(find.bySemanticsLabel('Photos'), findsNothing);
    await tapLabel(tester, 'Copy');
    expect(files.sent.last, ('copy', ''));
    expect(find.text('Image copied'), findsOneWidget);
  });

  testWidgets('a code that does not read cannot be exported', (
    WidgetTester tester,
  ) async {
    final FakeCodeMaker maker = FakeCodeMaker()..unreadable = true;
    final ProviderContainer c = await pumpApp(tester, maker: maker);
    await open(tester, c, createFormPath('wifi'));
    await fillWifi(tester);
    setDesign(tester, const CodeDesign(logo: LogoDesign(sign: LogoSign.wifi)));
    await tester.pumpAndSettle();

    await tapLabel(tester, 'Export');
    expect(find.byType(CheckSheet), findsOneWidget);
    expect(find.text('Does not read'), findsOneWidget);
    expect(find.text('Export stays off until the code reads.'), findsOneWidget);
    expect(find.bySemanticsLabel('Export as it is'), findsNothing);

    await tapLabel(tester, 'Remove the logo');
    expect(find.text('Does not read'), findsOneWidget);
    expect(find.bySemanticsLabel('Remove the logo'), findsNothing);
    await tapLabel(tester, 'Close');
    expect(find.byType(ExportSheet), findsNothing);
    expect(await rows(c), isEmpty);
    // The fix stays on the code.
    expect(
      tester
          .state<CreateFormPageState>(find.byType(CreateFormPage))
          .design
          .logo,
      isNull,
    );
  });

  testWidgets('a pale code is fixed from the check, then exported', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    await open(tester, c, createFormPath('wifi'));
    await fillWifi(tester);
    setDesign(tester, const CodeDesign(color: Color(0xFF7FDCC0)));
    await tester.pumpAndSettle();

    await tapLabel(tester, 'Export');
    expect(find.text('Reads, but not everywhere'), findsOneWidget);
    expect(find.bySemanticsLabel('Export as it is'), findsOneWidget);
    await tapLabel(tester, 'Use darker colours');
    expect(find.text('Ready to print'), findsOneWidget);
    await tapLabel(tester, 'Export');
    expect(find.byType(ExportSheet), findsOneWidget);

    final CodeRow row = (await rows(c)).single;
    final Map<String, Object?> style =
        (jsonDecode(row.design!) as Map<String, Object?>)['style']!
            as Map<String, Object?>;
    final Color saved = colorOf(style['color']! as String)!;
    expect(
      contrastRatio(saved, const Color(0xFFFFFFFF)),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('a warning can be passed over', (WidgetTester tester) async {
    final ProviderContainer c = await pumpApp(tester);
    await open(tester, c, createFormPath('wifi'));
    await fillWifi(tester);
    setDesign(tester, const CodeDesign(color: Color(0xFF7FDCC0)));
    await tester.pumpAndSettle();
    await tapLabel(tester, 'Export');
    await tapLabel(tester, 'Export as it is');
    expect(find.byType(ExportSheet), findsOneWidget);
    expect(await rows(c), hasLength(1));
  });

  testWidgets('My codes and an export keep one History row', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    await open(tester, c, createFormPath('wifi'));
    await fillWifi(tester);
    await tapLabel(tester, 'Save to My codes');
    await tapLabel(tester, 'Export');
    expect(find.byType(ExportSheet), findsOneWidget);
    expect(await rows(c), hasLength(1));
    final AppDatabase db = c.read(databaseProvider);
    expect(await db.select(db.myCodes).get(), hasLength(1));
  });
}
