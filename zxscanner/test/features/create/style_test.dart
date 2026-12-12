import 'dart:convert';
import 'dart:ui' show SemanticsAction;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/library.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/features/create/code_design.dart';
import 'package:zxscanner/features/create/colours.dart';
import 'package:zxscanner/features/create/create_form_page.dart';
import 'package:zxscanner/features/create/logo_image.dart';
import 'package:zxscanner/features/create/mask_picker.dart';
import 'package:zxscanner/features/create/style_editor.dart';

import '../../data/support.dart';
import '../../support/app.dart';
import '../../support/fake_code_files.dart';
import '../../support/fake_code_maker.dart';
import 'create_page_test.dart' show field, open, rows, type;

Map<String, Object?> savedStyle(CodeRow row) =>
    (jsonDecode(row.design!) as Map<String, Object?>)['style']!
        as Map<String, Object?>;

Future<void> fillWifi(WidgetTester tester) async {
  await type(tester, field('wifi', 'ssid'), 'Studio 5G');
  await type(tester, field('wifi', 'password'), 'lagoon-guest-24');
}

/// Scrolls the form to its style, under the fields.
Future<void> openStyle(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.byType(StyleControls),
    300,
    scrollable: find
        .descendant(
          of: find.byKey(const ValueKey<String>('create-settings')),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
}

/// The design of the code in the form.
CodeDesign formDesign(WidgetTester tester) =>
    tester.state<CreateFormPageState>(find.byType(CreateFormPage)).design;

Future<void> pickPart(WidgetTester tester, String part) async {
  // The tabs may have scrolled away under the code.
  await tester.ensureVisible(find.bySemanticsLabel(part).last);
  await tester.pumpAndSettle();
  await tester.tap(find.bySemanticsLabel(part).last);
  await tester.pumpAndSettle();
}

Future<void> tapVisible(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// Taps a tile of the row of styles, scrolled into view.
Future<void> preset(WidgetTester tester, String name) async {
  final Finder tile = find.descendant(
    of: find.byKey(const ValueKey<String>('create-presets')),
    matching: find.bySemanticsLabel(name),
  );
  await tester.scrollUntilVisible(
    tile,
    120,
    scrollable: find.descendant(
      of: find.byKey(const ValueKey<String>('create-presets')),
      matching: find.byType(Scrollable),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(tile);
  await tester.pumpAndSettle();
}

/// Closes the app so drift's stream timers run out.
Future<void> endApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  for (int i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }
}

void main() {
  group('saved styles', () {
    test('a style keeps its design and whether it is the default', () {
      const CodeDesign design = CodeDesign(
        color: Color(0xFF6D28D9),
        modules: ModuleShape.circle,
        frame: FrameDesign(above: 'Scan me'),
      );
      final String text = SavedStyle.encode(design, isDefault: true);
      final SavedStyle back = SavedStyle.of(
        StylePresetRow(
          id: 'a',
          name: 'Shop',
          style: text,
          position: 0,
          createdAt: DateTime.utc(2026),
          updatedAt: DateTime.utc(2026),
        ),
      );
      expect(back.design, design);
      expect(back.isDefault, isTrue);
      expect(CodeDesign.decode(text), design);
    });

    test('a new default style takes the place of the one before', () async {
      final AppDatabase db = testDatabase();
      addTearDown(db.close);
      final LibraryRepository library = LibraryRepository(db);
      Future<List<SavedStyle>> all() async => <SavedStyle>[
        for (final StylePresetRow r in await library.watchPresets().first)
          SavedStyle.of(r),
      ];

      await saveStyle(
        library,
        await all(),
        name: 'Shop',
        design: builtInDesigns['Dots']!,
        isDefault: true,
      );
      await saveStyle(
        library,
        await all(),
        name: 'Menu',
        design: builtInDesigns['Violet']!,
        isDefault: true,
      );
      final List<SavedStyle> styles = await all();
      expect(
        <String>[for (final SavedStyle s in styles) s.row.name],
        <String>['Shop', 'Menu'],
      );
      expect(
        <bool>[for (final SavedStyle s in styles) s.isDefault],
        <bool>[false, true],
      );
      expect(styles.first.design, builtInDesigns['Dots']);
    });
  });

  testWidgets('the style under the fields changes shape, colour and frame '
      'of the code', (WidgetTester tester) async {
    final FakeCodeMaker maker = FakeCodeMaker();
    final ProviderContainer c = await pumpApp(tester, maker: maker);
    await open(tester, c, createFormPath('wifi'));
    await fillWifi(tester);
    // No page of its own: the style is under the fields.
    expect(find.byKey(const ValueKey<String>('create-style')), findsNothing);
    await openStyle(tester);
    await tester.tap(find.bySemanticsLabel('Dots').first);
    await tester.pumpAndSettle();
    await pickPart(tester, 'Colour');
    await tapVisible(tester, find.bySemanticsLabel('Colour B91C1C'));
    await pickPart(tester, 'Frame');
    await type(
      tester,
      find.byKey(const ValueKey<String>('create-frame-above')),
      'Scan me',
    );

    await tester.tap(find.bySemanticsLabel('Export'));
    await tester.pumpAndSettle();
    final Map<String, Object?> style = savedStyle((await rows(c)).single);
    expect(style['modules'], 'circle');
    expect(style['eyes'], 'circle');
    expect(style['color'], '#ffb91c1c');
    expect((style['frame']! as Map<String, Object?>)['above'], 'Scan me');
  });

  testWidgets('a saved default style starts every new code and can go', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    await open(tester, c, createFormPath('wifi'));
    await openStyle(tester);
    await preset(tester, 'Lagoon');
    await preset(tester, 'Save');

    expect(find.text('Save as a style'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Save style'));
    await tester.pumpAndSettle();
    expect(find.text('Fill this in'), findsOneWidget);
    await type(
      tester,
      find.byKey(const ValueKey<String>('create-style-name')),
      'Shop',
    );
    await tester.tap(find.bySemanticsLabel('Use for every new code'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Save style'));
    await tester.pumpAndSettle();
    expect(find.text('Style saved'), findsOneWidget);
    final AppDatabase db = c.read(databaseProvider);
    final List<StylePresetRow> presets = await db.select(db.stylePresets).get();
    expect(presets.single.name, 'Shop');
    expect(SavedStyle.of(presets.single).isDefault, isTrue);
    expect(SavedStyle.of(presets.single).design, builtInDesigns['Lagoon']);

    await open(tester, c, createFormPath('text'));
    expect(formDesign(tester), builtInDesigns['Lagoon']);

    await openStyle(tester);
    await tester.tap(find.bySemanticsLabel('Delete “Shop”'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Delete'));
    await tester.pumpAndSettle();
    final List<StylePresetRow> left = await (db.select(
      db.stylePresets,
    )..where(($StylePresetsTable p) => p.deletedAt.isNull())).get();
    expect(left, isEmpty);
  });

  testWidgets('a logo raises error correction and can be removed', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    await open(tester, c, createFormPath('wifi'));
    await fillWifi(tester);
    await openStyle(tester);
    await pickPart(tester, 'Logo');
    await tester.tap(find.bySemanticsLabel('Wi‑Fi').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('rises to Q'), findsOneWidget);
    // The slider's start: 10 %.
    final Finder slider = find.byKey(
      const ValueKey<String>('create-logo-size'),
    );
    await tester.ensureVisible(slider);
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getTopLeft(slider) + const Offset(2, 22));
    await tester.pumpAndSettle();
    expect(find.text('10 %'), findsOneWidget);
    expect(find.textContaining('rises to M'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Export'));
    await tester.pumpAndSettle();
    final Map<String, Object?> style = savedStyle((await rows(c)).single);
    expect(style['logo'], <String, Object?>{
      'sign': 'wifi',
      'size': 0.1,
      'clear': true,
    });
  });

  testWidgets('a profile card with a round logo, kept and exported', (
    WidgetTester tester,
  ) async {
    final FakeCodeMaker maker = FakeCodeMaker();
    final FakeCodeFiles files = FakeCodeFiles();
    final ProviderContainer c = await pumpApp(
      tester,
      maker: maker,
      files: files,
    );
    await open(tester, c, createFormPath('wifi'));
    await fillWifi(tester);
    await openStyle(tester);
    await pickPart(tester, 'Logo');
    await tester.tap(find.bySemanticsLabel('Wi‑Fi').last);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Round logo'), findsOneWidget);

    await pickPart(tester, 'Frame');
    await tapVisible(
      tester,
      find.descendant(
        of: find.byKey(const ValueKey<String>('create-frame-templates')),
        matching: find.bySemanticsLabel('Profile'),
      ),
    );
    // The card's text is the network's name, not a sample.
    expect(find.text('Studio 5G'), findsWidgets);
    await tapVisible(tester, find.bySemanticsLabel('Regular').last);
    await tapVisible(tester, find.bySemanticsLabel('Spaced').last);
    // Shadow is on in a profile card: off and on again.
    await tapVisible(tester, find.bySemanticsLabel('Shadow').last);
    await tapVisible(tester, find.bySemanticsLabel('Shadow').last);

    await tester.tap(find.bySemanticsLabel('Export'));
    await tester.pumpAndSettle();
    final Map<String, Object?> style = savedStyle((await rows(c)).single);
    expect(style['logo'], <String, Object?>{
      'sign': 'wifi',
      'size': 0.2,
      'clear': true,
      'round': true,
    });
    final Map<String, Object?> frame = style['frame']! as Map<String, Object?>;
    expect(frame['below'], 'Studio 5G');
    expect(frame['shadow'], isTrue);
    expect(frame['lettering'], 'spaced');

    // Every export draws the card, its text and the round logo.
    for (final String format in <String>['SVG', 'PDF', 'PNG']) {
      await tapVisible(tester, find.bySemanticsLabel(format).last);
      await tapVisible(
        tester,
        find.bySemanticsLabel(format == 'PDF' ? 'Print' : 'Share').last,
      );
      final (String kind, BarcodeStyle drawn) = maker.drawn.last;
      expect(kind, format.toLowerCase());
      expect(drawn.card!.elevation, 0.04);
      expect(drawn.caption!.text, 'Studio 5G');
      expect(drawn.caption!.letterSpacing, 0.12);
      expect(
        drawn.logo!.image,
        const SignLogoImage(LogoSign.wifi, round: true),
      );
    }
    await endApp(tester);
  });

  testWidgets('sliders, a service logo in its colour and custom colours '
      'are saved', (WidgetTester tester) async {
    final ProviderContainer c = await pumpApp(tester);
    await open(tester, c, createFormPath('wifi'));
    await fillWifi(tester);
    await openStyle(tester);

    // Quiet zone: the format's standard (1 module from the fake maker),
    // then 3. Below the error correction and the mask.
    await tester.scrollUntilVisible(
      find.bySemanticsLabel('Quiet zone'),
      200,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey<String>('create-settings')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    final SemanticsFinder quiet = find.semantics.byLabel('Quiet zone');
    expect(
      tester.getSemantics(find.bySemanticsLabel('Quiet zone')).value,
      '1 module, standard',
    );
    tester.semantics.performAction(quiet, SemanticsAction.increase);
    await tester.pumpAndSettle();
    tester.semantics.performAction(quiet, SemanticsAction.increase);
    await tester.pumpAndSettle();
    expect(find.text('3 modules'), findsOneWidget);

    // A custom code colour by its hex code.
    await pickPart(tester, 'Colour');
    await tapVisible(tester, find.bySemanticsLabel('Custom…').first);
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey<String>('zx-color-hex')),
        matching: find.byType(EditableText),
      ),
      '2B4C7E',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('zx-color-done')));
    await tester.pumpAndSettle();
    expect(c.read(recentColoursProvider), <Color>[const Color(0xFF2B4C7E)]);

    // A paper plane on a plate of the code's colour, then its own.
    await pickPart(tester, 'Logo');
    await tapVisible(tester, find.bySemanticsLabel('Telegram'));
    await tapVisible(tester, find.bySemanticsLabel('Colour 229ED9'));

    // Larger text.
    await tapVisible(tester, find.bySemanticsLabel('Frame').last);
    await type(
      tester,
      find.byKey(const ValueKey<String>('create-frame-below')),
      'Guest Wi-Fi',
    );
    final SemanticsFinder text = find.semantics.byLabel('Text size');
    for (int i = 0; i < 3; i++) {
      tester.semantics.performAction(text, SemanticsAction.increase);
      await tester.pumpAndSettle();
    }

    await tester.tap(find.bySemanticsLabel('Export'));
    await tester.pumpAndSettle();
    final Map<String, Object?> style = savedStyle((await rows(c)).single);
    expect(style['color'], '#ff2b4c7e');
    expect(style['quietModules'], 3);
    expect(style['logo'], <String, Object?>{
      'sign': 'telegram',
      'size': 0.2,
      'clear': true,
      'color': '#ff229ed9',
    });
    expect((style['frame']! as Map<String, Object?>)['textSize'], 0.12);
    await endApp(tester);
  });

  testWidgets('a Swiss QR-bill keeps its own style', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    await open(tester, c, createFormPath('swiss'));
    expect(find.byKey(const ValueKey<String>('create-style')), findsNothing);
    expect(find.byType(StyleControls), findsNothing);
  });

  testWidgets('a wide window has the style beside the code', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester, size: desktopSize);
    await open(tester, c, createFormPath('wifi'));
    await fillWifi(tester);
    expect(find.byType(StyleControls), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('create-style')), findsNothing);
    await tester.tap(find.bySemanticsLabel('Soft'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Export'));
    await tester.pumpAndSettle();
    expect(savedStyle((await rows(c)).single)['modules'], 'rounded');
  });

  testWidgets('a profile card says the handle and follows the form until '
      'its text is edited', (WidgetTester tester) async {
    final FakeCodeMaker maker = FakeCodeMaker();
    final ProviderContainer c = await pumpApp(tester, maker: maker);
    await open(tester, c, createKindsPath);
    await tester.ensureVisible(find.bySemanticsLabel('Telegram'));
    await tester.tap(find.bySemanticsLabel('Telegram'));
    await tester.pumpAndSettle();
    await type(tester, field('link', 'value'), 'durov');
    await openStyle(tester);
    await pickPart(tester, 'Frame');
    await tapVisible(
      tester,
      find.descendant(
        of: find.byKey(const ValueKey<String>('create-frame-templates')),
        matching: find.bySemanticsLabel('Profile'),
      ),
    );
    expect(find.text('@DUROV'), findsWidgets);

    // A whole link names the same handle; the card follows.
    await type(tester, field('link', 'value'), 'https://t.me/pavel');
    await openStyle(tester);
    await pickPart(tester, 'Frame');
    final Finder below = find.descendant(
      of: find.byKey(const ValueKey<String>('create-frame-below')),
      matching: find.byType(EditableText),
    );
    expect(tester.widget<EditableText>(below).controller.text, '@PAVEL');
    // Text of one's own stays.
    await tester.ensureVisible(below);
    await tester.enterText(below, 'Pavel D.');
    await tester.pumpAndSettle();
    await type(tester, field('link', 'value'), 'durov');
    await tester.tap(find.bySemanticsLabel('Export'));
    await tester.pumpAndSettle();
    final Map<String, Object?> frame =
        savedStyle((await rows(c)).single)['frame']! as Map<String, Object?>;
    expect(frame['below'], 'Pavel D.');
    await endApp(tester);
  });

  testWidgets('error correction: Auto shows its level, a level chosen is '
      'kept and encoded, unless too little for the logo', (
    WidgetTester tester,
  ) async {
    final FakeCodeMaker maker = FakeCodeMaker();
    final ProviderContainer c = await pumpApp(tester, maker: maker);
    await open(tester, c, createFormPath('wifi'));
    await fillWifi(tester);
    await openStyle(tester);
    // In the Shape tab, as tiles like the mask's.
    expect(find.text('Auto picked M: recommended'), findsOneWidget);
    Finder tile(String level) =>
        find.byKey(ValueKey<String>('create-ecc-$level'));
    bool chosen(String level) =>
        tester.widget<ChoiceTile>(tile(level)).selected;
    Future<void> tapTile(String level) async {
      await tester.ensureVisible(tile(level));
      await tester.pumpAndSettle();
      await tester.tap(tile(level));
      await tester.pumpAndSettle();
    }

    await tapTile('quartile');
    expect(chosen('quartile'), isTrue);
    expect(chosen('auto'), isFalse);

    // A logo of a fifth, the default, is fine at Q; a larger one needs H.
    await pickPart(tester, 'Logo');
    await tester.tap(find.bySemanticsLabel('Wi‑Fi').last);
    await tester.pumpAndSettle();
    final Finder size = find.byKey(const ValueKey<String>('create-logo-size'));
    await tester.ensureVisible(size);
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getTopRight(size) + const Offset(-2, 22));
    await tester.pumpAndSettle();
    await pickPart(tester, 'Shape');
    expect(
      find.text('Q is too little for this logo: H is used'),
      findsOneWidget,
    );
    // L, M and Q are greyed out, and a tap on one does nothing.
    for (final String level in <String>['low', 'medium', 'quartile']) {
      expect(tester.widget<ChoiceTile>(tile(level)).onTap, isNull);
    }
    await tapTile('quartile');
    expect(
      find.text('Q is too little for this logo: H is used'),
      findsOneWidget,
    );
    // A small logo lets Q through again: the slider's start, 10 %.
    await pickPart(tester, 'Logo');
    await tester.ensureVisible(size);
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getTopLeft(size) + const Offset(2, 22));
    await tester.pumpAndSettle();
    await pickPart(tester, 'Shape');
    expect(chosen('quartile'), isTrue);

    await tester.tap(find.bySemanticsLabel('Export'));
    await tester.pumpAndSettle();
    expect(savedStyle((await rows(c)).single)['ecc'], 'quartile');
    expect(maker.encoded.last.errorCorrection, ErrorCorrection.quartile);
    await endApp(tester);
  });
}
