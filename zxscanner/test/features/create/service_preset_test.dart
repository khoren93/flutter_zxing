import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:flutter_zxing/scanner.dart' show LinkService, ScannerIcon;
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/features/create/code_design.dart';
import 'package:zxscanner/features/create/create_form_page.dart';
import 'package:zxscanner/features/create/create_kinds.dart';
import 'package:zxscanner/features/create/service_preset.dart';
import 'package:zxscanner/features/create/style_editor.dart';
import 'package:zxscanner/ui/controls.dart';

import '../../support/app.dart';
import 'create_page_test.dart' show field, open, path, type;
import 'my_code_test.dart' show addMine, tapLabel;
import 'samples.dart';
import 'style_test.dart' show endApp, openStyle, preset;

CodeDesign designOf(WidgetTester tester) =>
    tester.state<CreateFormPageState>(find.byType(CreateFormPage)).design;

/// A tile of the list of services.
Finder serviceTile(String name) => find.descendant(
  of: find.byKey(const ValueKey<String>('create-services')),
  matching: find.bySemanticsLabel(name),
);

Future<void> openServices(WidgetTester tester) async {
  final Finder row = find.byKey(const ValueKey<String>('create-link-service'));
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
}

void main() {
  test(
    "a service's profile code keeps error correction at Q, as Telegram's",
    () {
      final CodeDesign d = servicePreset(
        const CodeDesign(),
        LinkService.telegram,
        caption: '@khoren93',
      );
      expect(d.logo?.size, profileLogoSize);
      expect(
        d.toStyle().autoErrorCorrection(BarcodeFormat.qrCode),
        ErrorCorrection.quartile,
      );
    },
  );

  group('a service preset', () {
    test('puts the round logo in the code colour and a profile card on '
        'the style, keeping its colours', () {
      const CodeDesign base = CodeDesign(
        color: Color(0xFF6D28D9),
        modules: ModuleShape.circle,
      );
      final CodeDesign d = servicePreset(
        base,
        LinkService.telegram,
        caption: '@durov',
      );
      expect(d.color, base.color);
      expect(d.modules, ModuleShape.circle);
      expect(d.logo?.sign, LogoSign.telegram);
      expect(d.logo?.round, isTrue);
      // As Telegram draws it: in the code's colour.
      expect(d.logo?.color, isNull);
      expect(FrameTemplate.of(d), FrameTemplate.profile);
      expect(d.frame?.below, '@durov');
      // No logo for the service: the style as it is.
      expect(servicePreset(base, LinkService.spotify, caption: 'x'), base);
    });
  });

  testWidgets('Telegram starts as its profile code, the handle following '
      'the form', (WidgetTester tester) async {
    final ProviderContainer c = await pumpApp(tester);
    await open(tester, c, createKindsPath);
    await tester.ensureVisible(find.bySemanticsLabel('Telegram'));
    await tester.tap(find.bySemanticsLabel('Telegram'));
    await tester.pumpAndSettle();
    CodeDesign d = designOf(tester);
    expect(d.logo?.sign, LogoSign.telegram);
    expect(d.logo?.round, isTrue);
    expect(FrameTemplate.of(d), FrameTemplate.profile);
    expect(d.frame?.below, '@your_name');
    // Soft, as Telegram's own: rounded modules and eyes.
    expect(d.modules, ModuleShape.rounded);
    expect(d.eyes, FinderShape.rounded);

    await type(tester, field('link', 'value'), 'durov');
    d = designOf(tester);
    expect(d.logo?.sign, LogoSign.telegram);
    expect(FrameTemplate.of(d), FrameTemplate.profile);
    expect(d.frame?.below, '@DUROV');

    // Another service: its own profile code.
    await openServices(tester);
    await tester.tap(serviceTile('Instagram'));
    await tester.pumpAndSettle();
    d = designOf(tester);
    expect(d.logo?.sign, LogoSign.instagram);
    expect(d.frame?.below, '@DUROV');
    // A service without a logo: the plain style.
    await openServices(tester);
    await tester.ensureVisible(serviceTile('Spotify'));
    await tester.tap(serviceTile('Spotify'));
    await tester.pumpAndSettle();
    expect(designOf(tester), const CodeDesign());
    await endApp(tester);
  });

  testWidgets('a ready style keeps the logo and the card of the code', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    await open(tester, c, createKindsPath);
    await tester.ensureVisible(find.bySemanticsLabel('Telegram'));
    await tester.tap(find.bySemanticsLabel('Telegram'));
    await tester.pumpAndSettle();
    await openStyle(tester);
    await preset(tester, 'Dots');
    await preset(tester, 'Studio');
    await tester.tap(find.bySemanticsLabel('Done'));
    await tester.pumpAndSettle();
    final CodeDesign d = designOf(tester);
    // Studio's shapes; its own logo does not replace the code's.
    expect(d.modules, ModuleShape.circle);
    expect(d.eyes, FinderShape.rounded);
    expect(d.logo?.sign, LogoSign.telegram);
    expect(FrameTemplate.of(d), FrameTemplate.profile);
    await endApp(tester);
  });

  testWidgets('the default style keeps its colours under the service logo', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    await saveStyle(
      c.read(libraryProvider),
      const <SavedStyle>[],
      name: 'Shop',
      design: builtInDesigns['Violet']!,
      isDefault: true,
    );
    await open(tester, c, createFormPath('link', service: 'whatsApp'));
    final CodeDesign d = designOf(tester);
    expect(d.color, builtInDesigns['Violet']!.color);
    expect(d.modules, builtInDesigns['Violet']!.modules);
    expect(d.logo?.sign, LogoSign.whatsapp);
    expect(FrameTemplate.of(d), FrameTemplate.profile);
    await endApp(tester);
  });

  testWidgets('editing a made code keeps its style', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    final CodeRow row = await addMine(
      c,
      draftOf(CreateKind.link, <String, String>{
        'linkTo': 'service',
        'service': 'telegram',
        'value': 'durov',
      }),
      design: builtInDesigns['Dots']!,
    );
    await open(tester, c, AppSection.create.path);
    unawaited(c.read(routerProvider).push(myCodePath(row.id)));
    await tester.pumpAndSettle();
    await tapLabel(tester, 'Edit');
    expect(designOf(tester), builtInDesigns['Dots']);
    await type(tester, field('link', 'value'), 'pavel');
    await openServices(tester);
    await tester.tap(serviceTile('Instagram'));
    await tester.pumpAndSettle();
    expect(designOf(tester), builtInDesigns['Dots']);
    await endApp(tester);
  });

  testWidgets('New code: Text first, App after Link, three full rows', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    await open(tester, c, AppSection.create.path);
    final List<String> order = <String>[
      'Text',
      'Link',
      'App',
      'Wi‑Fi',
      'Contact',
      'Email',
      'Phone',
      'SMS',
      'Payment',
      'Event',
      'Location',
      'Product',
    ];
    final List<Offset> at = <Offset>[
      for (final String name in order)
        tester.getTopLeft(find.bySemanticsLabel(name).first),
    ];
    // Four in a row: Text leads, App follows Link, the third row is full.
    expect(at[0].dy, at[2].dy);
    expect(at[1].dx, lessThan(at[2].dx));
    expect(at[8].dy, greaterThan(at[4].dy));
    expect(at[8].dx, at[0].dx);
    expect(at[11].dy, at[8].dy);
    // Phone and SMS right of Email.
    expect(at[6].dy, at[5].dy);
    expect(at[7].dy, at[5].dy);
    expect(at[6].dx, greaterThan(at[5].dx));

    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('create-app')),
    );
    await tester.tap(find.byKey(const ValueKey<String>('create-app')));
    await tester.pumpAndSettle();
    expect(path(c), '/create/new/link');
    expect(find.text('WhatsApp'), findsOneWidget);
    expect(designOf(tester).logo?.sign, LogoSign.whatsapp);
    await endApp(tester);
  });

  for (final (String, Size) window in <(String, Size)>[
    ('phone', phoneSize),
    ('desktop', desktopSize),
  ]) {
    testWidgets('services are picked from two columns with their logos '
        '(${window.$1})', (WidgetTester tester) async {
      final ProviderContainer c = await pumpApp(tester, size: window.$2);
      await open(tester, c, createAppPath);
      await openServices(tester);
      final Offset a = tester.getTopLeft(serviceTile('WhatsApp'));
      final Offset b = tester.getTopLeft(serviceTile('Telegram'));
      final Offset next = tester.getTopLeft(serviceTile('Signal'));
      expect(a.dy, b.dy);
      expect(a.dx, lessThan(b.dx));
      expect(next.dx, a.dx);
      expect(next.dy, greaterThan(a.dy));
      // The chosen one is marked for screen readers.
      expect(
        tester.getSemantics(serviceTile('WhatsApp')),
        isSemantics(isSelected: true, isButton: true),
      );
      // The keyboard starts on it; Tab and Return pick the next.
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('create-services')),
        findsNothing,
      );
      expect(designOf(tester).logo?.sign, LogoSign.telegram);
      await endApp(tester);
    });
  }

  testWidgets('the services of the list of kinds show their logos', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    await open(tester, c, createKindsPath);
    for (final String name in <String>['WhatsApp', 'Telegram']) {
      final Finder chip = find.ancestor(
        of: find.text(name),
        matching: find.byType(ZxChip),
      );
      final ScannerIcon icon = tester.widget<ScannerIcon>(
        find.descendant(of: chip, matching: find.byType(ScannerIcon)),
      );
      expect(
        icon.icon,
        serviceIcon(
          LinkService.values.firstWhere(
            (LinkService s) => s.displayName == name,
          ),
        ),
      );
    }
    await endApp(tester);
  });
}
