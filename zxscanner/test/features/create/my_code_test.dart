import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/features/create/code_design.dart';
import 'package:zxscanner/features/create/code_image.dart';
import 'package:zxscanner/features/create/create_data.dart';
import 'package:zxscanner/features/create/create_draft.dart';
import 'package:zxscanner/features/create/create_form_page.dart';
import 'package:zxscanner/features/create/create_kinds.dart';
import 'package:zxscanner/features/create/logo_image.dart';
import 'package:zxscanner/features/create/my_code_page.dart';
import 'package:zxscanner/platform/screen_brightness.dart';

import '../../support/app.dart';
import '../../support/fake_code_files.dart';
import '../../support/fake_screen_brightness.dart';
import '../../support/fake_system_actions.dart';
import 'create_page_test.dart' show field, open, path, rows, type;
import 'samples.dart';
import 'style_test.dart' show endApp;

/// Saves [draft] into History and My codes, as the form does.
Future<CodeRow> addMine(
  ProviderContainer c,
  CreateDraft draft, {
  CodeDesign design = const CodeDesign(),
}) => saveMadeCode(
  c.read(historyProvider),
  c.read(libraryProvider),
  draft: draft,
  build: buildDraft(draft),
  design: design,
  mine: true,
);

CreateDraft get wifi => validSamples[CreateKind.wifi]!.$1;

CreateDraft get card => draftOf(CreateKind.contact, <String, String>{
  'name': 'Lilit Ohanyan',
  'phones': '+374 91 234567',
});

Future<void> tapLabel(WidgetTester tester, String label) async {
  await tester.tap(find.bySemanticsLabel(label).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a code opens full screen in one tap, brightness up and back', (
    WidgetTester tester,
  ) async {
    final FakeScreenBrightness brightness = FakeScreenBrightness();
    final FakeSystemActions system = FakeSystemActions();
    final ProviderContainer c = await pumpApp(
      tester,
      brightness: brightness,
      system: system,
    );
    final CodeRow row = await addMine(c, wifi);
    await open(tester, c, AppSection.create.path);

    await tapLabel(tester, 'Studio 5G');
    expect(path(c), myCodePath(row.id));
    expect(find.byType(MyCodePage), findsOneWidget);
    expect(brightness.raised, isTrue);
    expect(find.text('Brightness is up while this is open'), findsOneWidget);
    expect(find.text('Wi‑Fi · WPA2 / WPA3'), findsOneWidget);
    expect(find.text('lagoon-guest-24'), findsOneWidget);

    await tapLabel(tester, 'Copy the password');
    expect(system.copied, <String>['lagoon-guest-24']);

    await tapLabel(tester, 'Close');
    expect(find.byType(MyCodePage), findsNothing);
    expect(brightness.calls, <String>['raise', 'restore']);
    expect(brightness.raised, isFalse);
  });

  testWidgets('codes are swiped one after another', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    final CodeRow first = await addMine(c, wifi);
    await addMine(c, card);
    await open(tester, c, AppSection.create.path);
    unawaited(c.read(routerProvider).push(myCodePath(first.id)));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Code 1 of 2'), findsOneWidget);
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Code 2 of 2'), findsOneWidget);
    expect(find.text('Lilit Ohanyan'), findsOneWidget);
    expect(find.text('Name, Phone number'), findsOneWidget);
  });

  testWidgets('full screen draws the code in its card style', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    final CodeRow row = await addMine(
      c,
      wifi,
      design: FrameTemplate.profile.apply(
        const CodeDesign(logo: LogoDesign(sign: LogoSign.link)),
        '@studio',
      ),
    );
    await open(tester, c, AppSection.create.path);
    unawaited(c.read(routerProvider).push(myCodePath(row.id)));
    await tester.pumpAndSettle();
    final BarcodeStyle style = tester
        .widget<CodeImage>(
          find.descendant(
            of: find.byType(MyCodePage),
            matching: find.byType(CodeImage),
          ),
        )
        .style;
    expect(style.card!.elevation, 0.04);
    expect(style.caption!.text, '@studio');
    expect(style.caption!.letterSpacing, 0.12);
    expect(style.logo!.image, const SignLogoImage(LogoSign.link, round: true));
    await endApp(tester);
  });

  testWidgets('a code is shared as a picture', (WidgetTester tester) async {
    final FakeCodeFiles files = FakeCodeFiles();
    final ProviderContainer c = await pumpApp(tester, files: files);
    final CodeRow row = await addMine(c, wifi);
    await open(tester, c, AppSection.create.path);
    unawaited(c.read(routerProvider).push(myCodePath(row.id)));
    await tester.pumpAndSettle();
    await tapLabel(tester, 'Share');
    expect(files.sent, <(String, String)>[('share', 'studio-5g-wifi.png')]);
  });

  testWidgets('Edit opens the form with the values and style', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    final CodeRow row = await addMine(c, wifi, design: builtInDesigns['Dots']!);
    await open(tester, c, AppSection.create.path);
    unawaited(c.read(routerProvider).push(myCodePath(row.id)));
    await tester.pumpAndSettle();
    await tapLabel(tester, 'Edit');

    expect(find.byType(CreateFormPage), findsOneWidget);
    final EditableText ssid = tester.widget<EditableText>(
      find.descendant(
        of: field('wifi', 'ssid'),
        matching: find.byType(EditableText),
      ),
    );
    expect(ssid.controller.text, 'Studio 5G');
    expect(
      tester.state<CreateFormPageState>(find.byType(CreateFormPage)).design,
      builtInDesigns['Dots'],
    );
  });

  testWidgets('Edit saves the code in its place, the same id', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    final CodeRow row = await addMine(c, wifi);
    await open(tester, c, AppSection.create.path);
    unawaited(c.read(routerProvider).push(myCodePath(row.id)));
    await tester.pumpAndSettle();
    await tapLabel(tester, 'Edit');
    expect(find.bySemanticsLabel('Save to My codes'), findsNothing);

    await type(tester, field('wifi', 'ssid'), 'Studio 6G');
    await tapLabel(tester, 'Save changes');
    expect(find.text('Changes saved'), findsOneWidget);
    final List<CodeRow> saved = await rows(c);
    expect(saved, hasLength(1));
    expect(saved.single.id, row.id);
    expect(saved.single.title, 'Studio 6G');
    expect(saved.single.payload, contains('S:Studio 6G;'));
    expect(saved.single.updatedAt.isAfter(row.updatedAt), isTrue);
    final AppDatabase db = c.read(databaseProvider);
    expect(await db.select(db.myCodes).get(), hasLength(1));

    // An export after it keeps the one row too.
    await tapLabel(tester, 'Export');
    expect(await rows(c), hasLength(1));
  });

  testWidgets('removing the last code closes the page', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    final CodeRow row = await addMine(c, wifi);
    await open(tester, c, AppSection.create.path);
    unawaited(c.read(routerProvider).push(myCodePath(row.id)));
    await tester.pumpAndSettle();

    await tapLabel(tester, 'More');
    await tapLabel(tester, 'Remove from My codes');
    expect(find.byType(MyCodePage), findsNothing);
    final AppDatabase db = c.read(databaseProvider);
    expect(
      await (db.select(
        db.myCodes,
      )..where(($MyCodesTable m) => m.deletedAt.isNull())).get(),
      isEmpty,
    );
    // It stays in History.
    expect(await c.read(historyProvider).byId(row.id), isNotNull);
  });

  testWidgets('without a brightness control nothing says it is up', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(
      tester,
      brightness: const NoScreenBrightness(),
    );
    final CodeRow row = await addMine(c, wifi);
    await open(tester, c, myCodePath(row.id));
    expect(find.byType(MyCodePage), findsOneWidget);
    expect(find.text('Brightness is up while this is open'), findsNothing);
  });
}
