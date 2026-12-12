import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/features/create/create_form_page.dart';
import 'package:zxscanner/features/create/export_sheet.dart';
import 'package:zxscanner/platform/code_files.dart';
import 'package:zxscanner/platform/code_maker.dart';

import '../../support/app.dart';
import '../../support/fake_code_files.dart';
import '../../support/fake_code_maker.dart';

String path(ProviderContainer container) =>
    container.read(routerProvider).state.uri.path;

Future<void> open(WidgetTester tester, ProviderContainer c, String to) async {
  c.read(routerProvider).go(to);
  await tester.pumpAndSettle();
}

Finder field(String kind, String id) =>
    find.byKey(ValueKey<String>('create-$kind-$id'));

Future<void> type(WidgetTester tester, Finder f, String text) async {
  // Scrolled away under the style, the form's list has let it go: back up.
  final Finder list = find.descendant(
    of: find.byKey(const ValueKey<String>('create-settings')),
    matching: find.byType(Scrollable),
  );
  if (f.evaluate().isEmpty && list.evaluate().isNotEmpty) {
    await tester.scrollUntilVisible(f, -300, scrollable: list.first);
  }
  await tester.enterText(
    find.descendant(of: f, matching: find.byType(EditableText)),
    text,
  );
  await tester.pumpAndSettle();
}

Future<List<CodeRow>> rows(ProviderContainer c) {
  final AppDatabase db = c.read(databaseProvider);
  return db.select(db.codes).get();
}

void main() {
  testWidgets('the tab offers the frequent kinds and opens a form', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    await open(tester, c, AppSection.create.path);

    expect(find.text('My codes'.toUpperCase()), findsOneWidget);
    expect(find.text('Your Wi‑Fi or card, one tap away'), findsOneWidget);
    for (final String kind in <String>['Link', 'Wi‑Fi', 'Payment', 'Event']) {
      expect(find.bySemanticsLabel(kind), findsOneWidget, reason: kind);
    }
    await tester.tap(find.bySemanticsLabel('Wi‑Fi'));
    await tester.pumpAndSettle();
    expect(path(c), '/create/new/wifi');
    expect(find.text('Fill in the form'), findsOneWidget);
  });

  testWidgets('the form of a code takes the height of the tab bar', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    await open(tester, c, AppSection.create.path);
    expect(find.bySemanticsLabel('History'), findsOneWidget);
    await open(tester, c, createFormPath('wifi'));
    expect(find.bySemanticsLabel('History'), findsNothing);
    await open(tester, c, AppSection.create.path);
    expect(find.bySemanticsLabel('History'), findsOneWidget);
  });

  testWidgets('a QR code takes the mask picked at the bottom', (
    WidgetTester tester,
  ) async {
    final FakeCodeMaker maker = FakeCodeMaker();
    final ProviderContainer c = await pumpApp(tester, maker: maker);
    await open(tester, c, createFormPath('wifi'));
    // A network of its own: codes drawn once are kept for every test.
    await type(tester, field('wifi', 'ssid'), 'Mask Lab');
    await type(tester, field('wifi', 'password'), 'mask-lab-2026');
    // The form's code, not the samples of the styles.
    CodeSpec last() => maker.encoded.lastWhere(
      (CodeSpec s) => s.payload?.contains('Mask Lab') ?? false,
    );
    expect(last().mask, isNull);
    expect(last().writer.zxingOptions, isNull);
    Future<void> pick(String key) async {
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey<String>('create-masks')),
        200,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey<String>('create-settings')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      final Finder tile = find.byKey(ValueKey<String>('create-mask-$key'));
      await tester.scrollUntilVisible(
        tile,
        key == 'auto' ? -60 : 60,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey<String>('create-masks')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await tester.pumpAndSettle();
    }

    await pick('5');
    expect(last().mask, 5);
    expect(last().writer.zxingOptions, 'dataMask=5');
    await pick('auto');
    // Drawn before with no mask: the code comes from the cache.
    expect(
      tester
          .state<CreateFormPageState>(find.byType(CreateFormPage))
          .draft
          .value('mask'),
      isEmpty,
    );
  });

  testWidgets('a Wi-Fi form shows its code and saves it to History', (
    WidgetTester tester,
  ) async {
    final FakeCodeMaker maker = FakeCodeMaker();
    final ProviderContainer c = await pumpApp(tester, maker: maker);
    await open(tester, c, createFormPath('wifi'));

    await type(tester, field('wifi', 'ssid'), 'Studio 5G');
    await type(tester, field('wifi', 'password'), 'lagoon-guest-24');
    // The code itself; the style presets below have theirs.
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('create-code')),
        matching: find.byType(BarcodeView),
      ),
      findsOneWidget,
    );
    expect(
      maker.encoded.last.payload,
      'WIFI:T:WPA;S:Studio 5G;P:lagoon-guest-24;;',
    );

    await tester.tap(find.bySemanticsLabel('Export'));
    await tester.pumpAndSettle();
    final List<CodeRow> saved = await rows(c);
    expect(saved, hasLength(1));
    expect(saved.single.origin, CodeOrigin.created);
    expect(saved.single.kind, 'wifi');
    expect(saved.single.title, 'Studio 5G');
    expect(saved.single.format, 'qrCode');
    final Map<String, Object?> design =
        jsonDecode(saved.single.design!) as Map<String, Object?>;
    expect(design['kind'], 'wifi');
    expect(design['style'], isA<Map<String, Object?>>());
    expect(find.byType(ExportSheet), findsOneWidget);
  });

  testWidgets('Save to My codes puts it in My codes too', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    await open(tester, c, createFormPath('text'));
    await type(tester, field('text', 'text'), 'Hello');
    await tester.tap(find.bySemanticsLabel('Save to My codes'));
    await tester.pumpAndSettle();
    final AppDatabase db = c.read(databaseProvider);
    expect(await db.select(db.myCodes).get(), hasLength(1));

    await open(tester, c, AppSection.create.path);
    expect(find.text('Your Wi‑Fi or card, one tap away'), findsNothing);
    expect(find.text('Hello'), findsWidgets);
  });

  testWidgets('a date is picked from a calendar or typed', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester, size: desktopSize);
    await open(tester, c, createFormPath('event'));
    await type(tester, field('event', 'start'), '2027-03-14 18:30');
    await tester.tap(find.bySemanticsLabel('Pick a date').first);
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tap(find.text('20'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.byType(TimePickerDialog), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    EditableText text(Finder f) => tester.widget<EditableText>(
      find.descendant(of: f, matching: find.byType(EditableText)),
    );
    expect(text(field('event', 'start')).controller.text, '2027-03-20 18:30');

    // The end starts its calendar an hour after the start; cancelled, the
    // field stays empty.
    await tester.tap(find.bySemanticsLabel('Pick a date').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(text(field('event', 'end')).controller.text, isEmpty);

    await open(tester, c, createFormPath('gs1'));
    await type(tester, field('gs1', '17'), '271231');
    await tester.tap(find.bySemanticsLabel('Pick a date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(text(field('gs1', '17')).controller.text, '271215');
  });

  testWidgets('a wrong IBAN is marked and nothing can be saved', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    await open(tester, c, createFormPath('sepa'));

    await type(tester, field('sepa', 'name'), 'Radio Lumen e.V.');
    await type(tester, field('sepa', 'iban'), 'DE89 3704 0044 0532 0130 01');
    expect(
      find.text('The check digits do not match. Look at the digits again.'),
      findsOneWidget,
    );
    expect(find.text('1 field to fix'), findsOneWidget);
    expect(find.byType(BarcodeView), findsNothing);
    await tester.tap(find.bySemanticsLabel('Export'));
    await tester.pumpAndSettle();
    expect(await rows(c), isEmpty);

    await type(tester, field('sepa', 'iban'), 'DE89 3704 0044 0532 0130 00');
    expect(find.byType(BarcodeView), findsOneWidget);
  });

  testWidgets('a value the format cannot hold is said on its field', (
    WidgetTester tester,
  ) async {
    final FakeCodeMaker maker = FakeCodeMaker()..refused.add('too long');
    final ProviderContainer c = await pumpApp(tester, maker: maker);
    await open(tester, c, createFormPath('text'));
    await type(tester, field('text', 'text'), 'too long');
    expect(find.text('This format cannot hold it'), findsOneWidget);
    expect(find.text('Data too long'), findsOneWidget);
  });

  testWidgets('a service link starts from the list of kinds', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    await open(tester, c, createKindsPath);
    expect(find.text('APPS AND SERVICES'), findsOneWidget);
    await tester.ensureVisible(find.bySemanticsLabel('WhatsApp'));
    await tester.tap(find.bySemanticsLabel('WhatsApp'));
    await tester.pumpAndSettle();
    expect(path(c), '/create/new/link');
    await type(tester, field('link', 'value'), '+374 91 234567');
    await tester.scrollUntilVisible(
      find.text('https://wa.me/37491234567'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('https://wa.me/37491234567'), findsOneWidget);
  });

  testWidgets('the search of kinds finds services and kinds', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    await open(tester, c, createKindsPath);
    await tester.enterText(find.byType(EditableText).first, 'spot');
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Spotify'), findsOneWidget);
    expect(find.bySemanticsLabel('Wi‑Fi'), findsNothing);
    await tester.enterText(find.byType(EditableText).first, 'zzzz');
    await tester.pumpAndSettle();
    expect(find.text('No kind matches the search'), findsOneWidget);
  });

  testWidgets('a file becomes a binary code', (WidgetTester tester) async {
    final FakeCodeFiles files = FakeCodeFiles()
      ..file = PickedFile('key.bin', Uint8List.fromList(<int>[1, 2, 3]));
    final ProviderContainer c = await pumpApp(tester, files: files);
    await open(tester, c, createFormPath('file'));
    await tester.tap(find.bySemanticsLabel('Choose'));
    await tester.pumpAndSettle();
    expect(find.text('key.bin'), findsOneWidget);
    expect(find.text('3 bytes'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Export'));
    await tester.pumpAndSettle();
    final CodeRow row = (await rows(c)).single;
    expect(row.kind, 'binary');
    expect(row.bytes, <int>[1, 2, 3]);
  });

  testWidgets('a wide window puts the code beside the form', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester, size: desktopSize);
    await open(tester, c, createFormPath('wifi'));
    await type(tester, field('wifi', 'ssid'), 'Studio 5G');
    await type(tester, field('wifi', 'password'), 'lagoon-guest-24');
    // The style's presets are drawn in the form's column too.
    final Offset code = tester.getCenter(
      find
          .descendant(
            of: find.byKey(const ValueKey<String>('create-code')),
            matching: find.byType(BarcodeView),
          )
          .first,
    );
    final Offset form = tester.getCenter(field('wifi', 'ssid'));
    expect(code.dx, greaterThan(form.dx));
  });
}
