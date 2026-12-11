import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/preferences.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/app/store_links.dart';
import 'package:zxscanner/app/version.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/pdf_font.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/features/scan/code_formats.dart';
import 'package:zxscanner/features/settings/about_page.dart';
import 'package:zxscanner/features/settings/online.dart';
import 'package:zxscanner/features/settings/privacy.dart';
import 'package:zxscanner/features/settings/settings_page.dart';
import 'package:zxscanner/platform/location.dart';
import 'package:zxscanner/ui/controls.dart';
import 'package:zxscanner/ui/dropdown.dart';
import 'package:zxscanner/ui/theme.dart';
import 'package:zxscanner/ui/tokens.dart';

import '../support/app.dart';
import '../support/fake_location.dart';
import '../support/fake_pdf_font.dart';
import '../support/fake_scanners.dart';
import '../support/fake_system_actions.dart';

/// The switch of the row [label].
Finder _switch(String label) => find.byWidgetPredicate(
  (Widget w) => w is ZxSwitch && w.semanticLabel == label,
);

/// Scrolls to [finder] and taps it.
Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
}

/// Opens [location] and waits for it.
Future<void> _open(
  WidgetTester tester,
  ProviderContainer container,
  String location,
) async {
  container.read(routerProvider).go(location);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the theme and the accent change at once', (
    WidgetTester tester,
  ) async {
    final ProviderContainer container = await pumpApp(
      tester,
      size: const Size(390, 1400),
    );
    await _open(tester, container, settingsPath);
    ZxTheme theme() => ZxTheme.of(tester.element(find.byType(SettingsPage)));
    expect(theme().accent, ZxAccent.mint);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(container.read(themeModeProvider), ThemeMode.dark);
    expect(theme().colors.surface, ZxColors.dark.surface);

    await tester.tap(find.bySemanticsLabel('Violet'));
    await tester.pumpAndSettle();
    expect(container.read(accentProvider), ZxAccent.violet);
    expect(theme().accent, ZxAccent.violet);
    expect(theme().colors.primaryFill, ZxAccent.violet.fill);
    expect(theme().colors.lockInk, ZxAccent.violet.inkDark);
  });

  testWidgets('Codes to read narrows what the camera reads', (
    WidgetTester tester,
  ) async {
    final FakeScanners scanners = FakeScanners();
    final ProviderContainer container = await pumpApp(
      tester,
      scanners: scanners,
      size: const Size(390, 1000),
    );
    expect(scanners.controller!.formats, isNull);
    expect(scanners.controller!.options.tryInvert, isTrue);

    await _open(tester, container, settingsPath);
    expect(find.text('All 17'), findsOneWidget);
    await tester.tap(find.text('Codes to read'));
    await tester.pumpAndSettle();
    expect(find.text('8 of 8'), findsOneWidget);

    // With every kind read, a tap leaves one out.
    await tester.tap(find.text('MaxiCode'));
    await tester.pumpAndSettle();
    expect(find.text('7 of 8'), findsOneWidget);
    await tester.tap(find.text('Telepen'));
    await _tap(tester, _switch('Light codes on dark'));
    await tester.pumpAndSettle();
    expect(find.text('8 of 9'), findsOneWidget);

    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    expect(container.read(readFormatsProvider).formats, isNull);
    await tester.tap(find.text('Only these'));
    await tester.pumpAndSettle();
    final Set<BarcodeFormat> formats = container
        .read(readFormatsProvider)
        .formats!;
    expect(formats, isNot(contains(BarcodeFormat.maxiCode)));
    expect(formats, isNot(contains(BarcodeFormat.telepen)));
    expect(formats, contains(BarcodeFormat.eanUpc));

    await _open(tester, container, AppSection.scan.path);
    expect(scanners.controller!.formats, formats);
    expect(scanners.controller!.options.tryInvert, isFalse);

    await _open(tester, container, settingsPath);
    expect(find.text('15 of 17'), findsOneWidget);
  });

  testWidgets('online features are off until turned on', (
    WidgetTester tester,
  ) async {
    final ProviderContainer container = await pumpApp(
      tester,
      size: const Size(390, 1400),
    );
    await _open(tester, container, settingsPath);
    expect(find.text('All off'), findsOneWidget);
    await tester.tap(find.text('Online features'));
    await tester.pumpAndSettle();
    for (final String label in <String>[
      'Check with Safe Browsing',
      'See where short links lead',
      'Products',
      'Books',
      'Vehicles',
    ]) {
      expect(tester.widget<ZxSwitch>(_switch(label)).value, isFalse);
    }
    await _tap(tester, _switch('Books'));
    await tester.pumpAndSettle();
    expect(
      container.read(onlineFeaturesProvider).allows(OnlineFeature.books),
      isTrue,
    );
    await _open(tester, container, settingsPath);
    expect(find.text('1 on'), findsOneWidget);
  });

  testWidgets('the PDF font downloads after asking, and is deleted', (
    WidgetTester tester,
  ) async {
    final FakePdfFontSource source = FakePdfFontSource();
    final ProviderContainer container = await pumpApp(
      tester,
      size: const Size(390, 1600),
      pdfFont: source,
    );
    await _open(tester, container, settingsOnlinePath);
    expect(find.text('Font for PDFs'), findsOneWidget);
    expect(
      find.text(
        'Cyrillic and Armenian letters in PDFs. About 62 KB from '
        'khoren.dev',
      ),
      findsOneWidget,
    );

    // Not now: nothing is requested.
    await tester.tap(find.text('Download'));
    await tester.pumpAndSettle();
    expect(find.text('Download a font for PDFs?'), findsOneWidget);
    expect(find.textContaining('nothing about you'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(source.downloads, 0);

    // Offline: it says so.
    await tester.tap(find.text('Download'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Download').last);
    await tester.pumpAndSettle();
    expect(source.downloads, 1);
    expect(find.text('The font could not be downloaded'), findsOneWidget);

    source.font = testPdfFont();
    await tester.tap(find.text('Download'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Download').last);
    await tester.pumpAndSettle();
    final int kb = (source.font!.length / 1024).round();
    expect(
      find.text('Downloaded, $kb KB: PDFs show Cyrillic and Armenian letters'),
      findsOneWidget,
    );
    expect(container.read(pdfFontProvider).value!.font, isNotNull);

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(container.read(pdfFontProvider).value!.font, isNull);
    expect(find.text('Download'), findsOneWidget);
    // Online features count only the switches.
    await _open(tester, container, settingsPath);
    expect(find.text('All off'), findsOneWidget);
  });

  testWidgets('Save the place asks for the location; refused, it stays off', (
    WidgetTester tester,
  ) async {
    final FakeLocation location = FakeLocation()
      ..allowed = LocationAccess.denied
      ..answer = LocationAccess.deniedForever;
    final ProviderContainer container = await pumpApp(
      tester,
      location: location,
    );
    await _open(tester, container, settingsPrivacyPath);
    expect(location.questions, 0, reason: 'asked only when turned on');

    await _tap(tester, _switch('Save the place'));
    await tester.pumpAndSettle();
    expect(location.questions, 1);
    expect(container.read(privacyProvider).place, isFalse);
    expect(tester.widget<ZxSwitch>(_switch('Save the place')).value, isFalse);
    expect(find.text('Location is not allowed'), findsOneWidget);
    await tester.tap(find.text('Open Settings'));
    await tester.pumpAndSettle();
    expect(location.settingsOpened, <LocationAccess>[
      LocationAccess.deniedForever,
    ]);

    // Allowed in the system's settings meanwhile: on at once.
    location.answer = LocationAccess.allowed;
    await _tap(tester, _switch('Save the place'));
    await tester.pumpAndSettle();
    expect(container.read(privacyProvider).place, isTrue);
    expect(find.text('Location is not allowed'), findsNothing);

    // Off asks nothing.
    await _tap(tester, _switch('Save the place'));
    await tester.pumpAndSettle();
    expect(container.read(privacyProvider).place, isFalse);
    expect(location.questions, 2);
  });

  testWidgets('Save the place says when location services are off', (
    WidgetTester tester,
  ) async {
    final FakeLocation location = FakeLocation()
      ..answer = LocationAccess.serviceOff;
    final ProviderContainer container = await pumpApp(
      tester,
      location: location,
    );
    await _open(tester, container, settingsPrivacyPath);
    await _tap(tester, _switch('Save the place'));
    await tester.pumpAndSettle();
    expect(find.text('Location services are off'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(location.settingsOpened, isEmpty);
    expect(container.read(privacyProvider).place, isFalse);
  });

  testWidgets('Save the place stays off where the place cannot be known', (
    WidgetTester tester,
  ) async {
    final FakeLocation location = FakeLocation()
      ..answer = LocationAccess.unavailable;
    final ProviderContainer container = await pumpApp(
      tester,
      location: location,
    );
    await _open(tester, container, settingsPrivacyPath);
    await _tap(tester, _switch('Save the place'));
    await tester.pumpAndSettle();
    expect(find.text('This device cannot tell where it is'), findsOneWidget);
    expect(container.read(privacyProvider).place, isFalse);

    // Without a settings page to open, a refusal is a notice.
    location
      ..answer = LocationAccess.deniedForever
      ..canOpenSettings = false;
    await _tap(tester, _switch('Save the place'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Save the place stays off'), findsOneWidget);
    expect(find.text('Open Settings'), findsNothing);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('Privacy keeps the place off and clears History after asking', (
    WidgetTester tester,
  ) async {
    final ProviderContainer container = await pumpApp(tester);
    final HistoryRepository history = container.read(historyProvider);
    await tester.runAsync(
      () => history.addAll(<NewCode>[
        for (final String p in <String>['a', 'b'])
          NewCode(origin: CodeOrigin.camera, format: 'qrCode', payload: p),
      ]),
    );
    // A product looked up online says what was scanned.
    final AppDatabase db = container.read(databaseProvider);
    await tester.runAsync(
      () => db
          .into(db.onlineFacts)
          .insert(
            OnlineFactsCompanion.insert(
              key: 'product:5901234123457',
              fetchedAt: DateTime.utc(2026),
            ),
          ),
    );
    await _open(tester, container, settingsPrivacyPath);
    expect(tester.widget<ZxSwitch>(_switch('Save the place')).value, isFalse);
    await _tap(tester, _switch('Save the place'));
    await _tap(tester, _switch('Pictures of the codes'));
    await tester.pumpAndSettle();
    expect(
      container.read(privacyProvider),
      const PrivacySettings(images: false, place: true),
    );

    await _tap(tester, find.byType(ZxDropdown<Retention>));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(CompositedTransformFollower),
        matching: find.text('1 month'),
      ),
    );
    await tester.pumpAndSettle();
    expect(container.read(privacyProvider).keep, Retention.month);

    // Cancel keeps everything.
    await _tap(tester, find.text('Clear History'));
    await tester.pumpAndSettle();
    expect(find.text('Clear History?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await tester.runAsync(history.list), hasLength(2));

    await _tap(tester, find.text('Clear History'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(await tester.runAsync(history.list), isEmpty);
    expect(await tester.runAsync(db.select(db.onlineFacts).get), isEmpty);
    expect(find.text('History is clear'), findsOneWidget);
  });

  testWidgets('About shows the version and opens the links', (
    WidgetTester tester,
  ) async {
    final FakeSystemActions system = FakeSystemActions();
    final ProviderContainer container = await pumpApp(
      tester,
      system: system,
      size: const Size(390, 1400),
    );
    await _open(tester, container, settingsPath);
    await tester.tap(find.text('Made with flutter_zxing'));
    await tester.tap(find.text('ZXScanner'));
    await tester.pumpAndSettle();
    expect(find.text('$appVersion ($appBuild)'), findsOneWidget);
    await tester.tap(find.text('Source code'));
    await tester.tap(find.text('Made with flutter_zxing'));
    await tester.tap(find.text('Privacy policy'));
    await tester.pumpAndSettle();
    expect(system.opened, <Uri>[
      flutterZxingUrl,
      sourceCodeUrl,
      flutterZxingUrl,
      privacyPolicyUrl,
    ]);

    await tester.tap(find.text('Open-source licences'));
    await tester.pumpAndSettle();
    expect(find.byType(LicensePage), findsOneWidget);
  });

  testWidgets('About shows what is new, rates and tells a friend', (
    WidgetTester tester,
  ) async {
    final FakeSystemActions system = FakeSystemActions();
    final ProviderContainer container = await pumpApp(
      tester,
      system: system,
      size: const Size(390, 1400),
    );
    await _open(tester, container, settingsAboutPath);
    await tester.tap(find.text('Rate ZXScanner'));
    await tester.tap(find.text('Tell a friend'));
    await tester.pumpAndSettle();
    expect(system.opened, <Uri>[rateUrl()]);
    expect(system.shared.single, contains('$sourceCodeUrl'));
    expect(system.shared.single, startsWith('ZXScanner scans and makes'));

    await tester.tap(find.text('What’s new in 2.0'));
    await tester.pumpAndSettle();
    expect(container.read(routerProvider).state.uri.path, settingsWhatsNewPath);
    expect(find.text('Reads 17 kinds of codes'), findsOneWidget);
    expect(find.text('Still free'), findsOneWidget);
  });

  test('the version About shows is the one of pubspec.yaml', () {
    final String version = RegExp(
      r'^version: (\S+)$',
      multiLine: true,
    ).firstMatch(File('pubspec.yaml').readAsStringSync())![1]!;
    expect(version, '$appVersion+$appBuild');
  });

  test('every accent keeps text readable', () {
    double contrast(Color a, Color b) {
      final double la = a.computeLuminance();
      final double lb = b.computeLuminance();
      return (la > lb ? la + 0.05 : lb + 0.05) /
          (la > lb ? lb + 0.05 : la + 0.05);
    }

    for (final ZxAccent accent in ZxAccent.values) {
      for (final (ZxColors base, bool dark, bool hc, double text)
          in <(ZxColors, bool, bool, double)>[
            (ZxColors.light, false, false, 4.5),
            (ZxColors.dark, true, false, 4.5),
            (ZxColors.lightHighContrast, false, true, 7),
            (ZxColors.darkHighContrast, true, true, 7),
          ]) {
        final ZxColors c = base.withAccent(
          accent,
          dark: dark,
          highContrast: hc,
        );
        final String what = '${accent.name}, dark $dark, contrast $hc';
        expect(
          contrast(c.onPrimaryFill, c.primaryFill),
          greaterThanOrEqualTo(text),
          reason: what,
        );
        for (final Color ground in <Color>[c.surface, c.raised]) {
          expect(
            contrast(c.lockInk, ground),
            greaterThanOrEqualTo(text),
            reason: what,
          );
        }
      }
    }
  });
}
