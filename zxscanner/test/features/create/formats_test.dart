import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/features/create/by_format.dart';
import 'package:zxscanner/features/create/create_form_page.dart';
import 'package:zxscanner/features/create/create_kinds.dart';
import 'package:zxscanner/features/create/format_fit.dart';
import 'package:zxscanner/features/scan/code_formats.dart';
import 'package:zxscanner/platform/code_maker.dart';

import '../../support/app.dart';
import '../../support/fake_code_maker.dart';

Future<void> _open(WidgetTester tester, ProviderContainer c, String to) async {
  c.read(routerProvider).go(to);
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String kind, String id, String text) =>
    tester
        .enterText(
          find.descendant(
            of: find.byKey(ValueKey<String>('create-$kind-$id')),
            matching: find.byType(EditableText),
          ),
          text,
        )
        .then((_) => tester.pumpAndSettle());

/// The page's list, down the screen.
Finder get _page => find
    .byWidgetPredicate(
      (Widget w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    )
    .first;

/// Taps a choice of the open menu, scrolled into its list first.
Future<void> _choose(WidgetTester tester, Finder item) async {
  await tester.ensureVisible(item);
  await tester.pumpAndSettle();
  await tester.tap(item, warnIfMissed: false);
  await tester.pumpAndSettle();
}

Future<void> _openMenu(WidgetTester tester) async {
  final Finder menu = find.bySemanticsLabel('Format');
  await tester.ensureVisible(menu);
  await tester.tap(menu);
  await tester.pumpAndSettle();
}

CreateFormPageState _form(WidgetTester tester) =>
    tester.state<CreateFormPageState>(find.byType(CreateFormPage));

void main() {
  group('Codes to read', () {
    test('each family lists the formats its filter finds', () {
      List<String> names(CodeFamily f) => <String>[
        for (final BarcodeFormat v in f.includes) v.displayName,
      ];
      expect(names(CodeFamily.eanUpc), <String>[
        'EAN-13',
        'EAN-8',
        'UPC-A',
        'UPC-E',
        'ISBN',
      ]);
      expect(names(CodeFamily.code39), <String>[
        'Code 39 Standard',
        'Code 39 Extended',
        'Code 32',
        'Pharmazentralnummer',
      ]);
      expect(names(CodeFamily.dataBar), hasLength(6));
      expect(names(CodeFamily.itf), <String>['ITF', 'ITF-14']);
      expect(names(CodeFamily.aztec), <String>['Aztec Code', 'Aztec Rune']);
      // MicroPDF417 is a family of its own.
      expect(names(CodeFamily.pdf417), <String>['PDF417', 'Compact PDF417']);
      expect(names(CodeFamily.qrCode), <String>[
        'QR Code Model 1',
        'QR Code Model 2',
      ]);
      expect(names(CodeFamily.telepen), <String>[
        'Telepen Alpha',
        'Telepen Numeric',
      ]);
      expect(names(CodeFamily.code128), <String>['Code 128']);
      // Every format read is in one family, once.
      final List<BarcodeFormat> all = <BarcodeFormat>[
        for (final CodeFamily f in CodeFamily.values) ...f.includes,
      ];
      expect(all.toSet(), hasLength(all.length));
      for (final BarcodeFormat f in BarcodeFormat.values) {
        if (f.canRead && f.symbology != f) {
          expect(all, contains(f), reason: f.name);
        }
      }
    });

    testWidgets('the page shows the totals and what each family includes', (
      WidgetTester tester,
    ) async {
      final ProviderContainer c = await pumpApp(
        tester,
        size: const Size(390, 1400),
      );
      await _open(tester, c, settingsFormatsPath);
      final int formats = CodeFamily.formatCount(CodeFamily.values);
      expect(formats, 34);
      expect(find.text('Reads 17 kinds, $formats formats'), findsOneWidget);
      expect(
        find.text('EAN / UPC: EAN-13, EAN-8, UPC-A, UPC-E, ISBN'),
        findsOneWidget,
      );
      expect(find.text('Aztec: Aztec Code, Aztec Rune'), findsOneWidget);
      // A family of one format needs no line.
      expect(
        find.byKey(const ValueKey<String>('formats-includes-code128')),
        findsNothing,
      );

      await tester.tap(find.text('MaxiCode'));
      await tester.pumpAndSettle();
      expect(
        find.text('Reads 16 kinds, ${formats - 1} formats'),
        findsOneWidget,
      );
    });
  });

  group('the format menu', () {
    test('Text offers the barcodes that hold text, 2D codes first', () {
      final List<BarcodeFormat> text = CreateKind.text.formats;
      expect(text, contains(BarcodeFormat.code128));
      expect(text, containsAll(textBarcodes));
      expect(
        text.indexWhere((BarcodeFormat f) => f.isLinear),
        greaterThan(text.lastIndexWhere((BarcodeFormat f) => f.isMatrix)),
      );
      // A link keeps to the 2D codes.
      expect(CreateKind.link.formats, isNot(contains(BarcodeFormat.code128)));
      // Every other writable format with a text input holds only a
      // special value.
      for (final BarcodeFormat f in writableFormats) {
        final BarcodeInput input = f.input!;
        if (!input.digitsOnly && !text.contains(f)) {
          expect(
            <BarcodeFormat>[
              BarcodeFormat.isbn,
              BarcodeFormat.dataBarExpanded,
              BarcodeFormat.dataBarExpandedStacked,
              BarcodeFormat.dxFilmEdge,
              BarcodeFormat.telepenAlpha,
            ],
            contains(f),
            reason: f.name,
          );
        }
      }
    });

    test('a format that surely cannot hold the text says why', () {
      expect(fitProblem(BarcodeFormat.code128, 'Hello'), isNull);
      expect(fitProblem(BarcodeFormat.code128, 'Привет'), FitProblem.latin1);
      expect(fitProblem(BarcodeFormat.code39, 'Hello'), FitProblem.code39);
      expect(fitProblem(BarcodeFormat.code39, 'HELLO 42'), isNull);
      expect(fitProblem(BarcodeFormat.code93, 'Café'), FitProblem.ascii);
      expect(fitProblem(BarcodeFormat.codabar, 'A40156B'), isNull);
      expect(fitProblem(BarcodeFormat.codabar, '40156'), FitProblem.codabar);
      expect(fitProblem(BarcodeFormat.microQrCode, '1' * 35), isNull);
      expect(
        fitProblem(BarcodeFormat.microQrCode, '1' * 36),
        FitProblem.tooLong,
      );
      expect(fitProblem(BarcodeFormat.microQrCode, 'hello world, hi'), isNull);
      expect(
        fitProblem(BarcodeFormat.microQrCode, 'hello world, hi!'),
        FitProblem.tooLong,
      );
      expect(fitProblem(BarcodeFormat.qrCode, 'x' * 2953), isNull);
      expect(fitProblem(BarcodeFormat.qrCode, 'x' * 2954), FitProblem.tooLong);
      expect(fitProblem(BarcodeFormat.ean13, 'abc'), FitProblem.digitsOnly);
      // Every example of the library fits its own format.
      for (final BarcodeFormat f in writableFormats) {
        expect(fitProblem(f, f.input!.example), isNull, reason: f.name);
      }
    });

    testWidgets('Text offers Code 128 and greys out what cannot hold it', (
      WidgetTester tester,
    ) async {
      final ProviderContainer c = await pumpApp(
        tester,
        size: const Size(390, 1400),
      );
      await _open(tester, c, createFormPath('text'));
      await _type(tester, 'text', 'text', 'Hello, world');
      await _openMenu(tester);

      expect(find.bySemanticsLabel('Code 128'), findsOneWidget);
      final Finder code39 = find.bySemanticsLabel(
        r'Code 39, Capitals, digits and - . $ / + % only',
      );
      expect(code39, findsOneWidget);
      await _choose(tester, code39);
      // Nothing chosen: the menu stays open.
      expect(_form(tester).draft.format, BarcodeFormat.qrCode);

      await _choose(tester, find.bySemanticsLabel('Code 128'));
      expect(_form(tester).draft.format, BarcodeFormat.code128);
    });

    testWidgets('More formats… opens Any format with the text', (
      WidgetTester tester,
    ) async {
      final ProviderContainer c = await pumpApp(
        tester,
        size: const Size(390, 1400),
      );
      await _open(tester, c, createFormPath('text'));
      await _type(tester, 'text', 'text', 'Hello, world');
      await _openMenu(tester);
      await _choose(tester, find.bySemanticsLabel('More formats…'));

      final Uri uri = c.read(routerProvider).state.uri;
      expect(uri.path, '/create/new/anyFormat');
      // The text stays out of the address.
      expect(uri.toString(), isNot(contains('Hello')));
      expect(_form(tester).draft.kind, CreateKind.anyFormat);
      expect(_form(tester).draft.value('data'), 'Hello, world');
      expect(_form(tester).draft.format, BarcodeFormat.qrCode);
    });

    testWidgets('a payment has no More formats…', (WidgetTester tester) async {
      final ProviderContainer c = await pumpApp(tester);
      await _open(tester, c, createFormPath('upi'));
      expect(find.bySemanticsLabel('Format'), findsNothing);
    });
  });

  group('By format', () {
    test('every writable format once, 2D codes first', () {
      final List<BarcodeFormat> order = byFormatOrder();
      expect(order.toSet(), writableFormats.toSet());
      expect(order, hasLength(writableFormats.length));
      expect(order.first, BarcodeFormat.qrCode);
      expect(kindForFormat(BarcodeFormat.ean13), CreateKind.product);
      expect(kindForFormat(BarcodeFormat.isbn), CreateKind.product);
      expect(kindForFormat(BarcodeFormat.code128), CreateKind.anyFormat);
    });

    testWidgets('the Create tab lists every format and opens its kind', (
      WidgetTester tester,
    ) async {
      final FakeCodeMaker maker = FakeCodeMaker();
      final ProviderContainer c = await pumpApp(tester, maker: maker);
      await _open(tester, c, AppSection.create.path);
      final Finder page = _page;
      final Set<BarcodeFormat> seen = <BarcodeFormat>{};
      for (final BarcodeFormat f in byFormatOrder()) {
        final Finder tile = find.byKey(ValueKey<String>('by-format-${f.name}'));
        await tester.scrollUntilVisible(tile, 200, scrollable: page);
        expect(tile, findsOneWidget, reason: f.name);
        seen.add(f);
      }
      expect(seen, hasLength(writableFormats.length));
      // The samples are made by the library's writer, with its examples.
      expect(
        maker.encoded.map((CodeSpec s) => s.format),
        contains(BarcodeFormat.dxFilmEdge),
      );

      await _open(tester, c, AppSection.create.path);
      tester.state<ScrollableState>(page).position.jumpTo(0);
      await tester.pump();
      final Finder ean = find.byKey(const ValueKey<String>('by-format-ean13'));
      await tester.scrollUntilVisible(ean, 200, scrollable: page);
      await tester.ensureVisible(ean);
      await tester.pumpAndSettle();
      await tester.tap(ean);
      await tester.pumpAndSettle();
      expect(_form(tester).draft.kind, CreateKind.product);
      expect(_form(tester).draft.format, BarcodeFormat.ean13);

      await _open(tester, c, AppSection.create.path);
      tester.state<ScrollableState>(page).position.jumpTo(0);
      await tester.pump();
      final Finder code128 = find.byKey(
        const ValueKey<String>('by-format-code128'),
      );
      await tester.scrollUntilVisible(code128, 200, scrollable: page);
      await tester.ensureVisible(code128);
      await tester.pumpAndSettle();
      await tester.tap(code128);
      await tester.pumpAndSettle();
      expect(_form(tester).draft.kind, CreateKind.anyFormat);
      expect(_form(tester).draft.format, BarcodeFormat.code128);
    });

    for (final (String name, Size size, double scale)
        in <(String, Size, double)>[
          ('phone', phoneSize, 1),
          ('narrow phone', const Size(320, 640), 1),
          ('phone, text 200 %', phoneSize, 2),
          ('narrow phone, text 200 %', const Size(320, 640), 2),
          ('desktop', desktopSize, 1),
        ]) {
      testWidgets('the tiles do not overflow: $name', (
        WidgetTester tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final ProviderContainer c = await pumpApp(tester, size: size);
        await _open(tester, c, AppSection.create.path);
        final Finder page = _page;
        for (final BarcodeFormat f in <BarcodeFormat>[
          BarcodeFormat.qrCode,
          BarcodeFormat.dataBarExpandedStacked,
          BarcodeFormat.dxFilmEdge,
        ]) {
          await tester.scrollUntilVisible(
            find.byKey(ValueKey<String>('by-format-${f.name}')),
            200,
            scrollable: page,
            // One square tile a row at large text: a long way down.
            maxScrolls: 200,
          );
          expect(tester.takeException(), isNull, reason: f.name);
        }
      });
    }
  });
}
