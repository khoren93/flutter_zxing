// Renders the app's screens with the real fonts into build/screens/, to
// compare them with the canvas. Not part of `flutter test`:
//
//   flutter test test_screens --update-goldens
//
// Text in Cyrillic, Armenian and other scripts uses the system font, which
// tests do not have: it shows as boxes, wider than real letters.
//
// The pictures are not kept in git.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/app.dart';
import 'package:zxscanner/app/preferences.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/features/onboarding/onboarding_page.dart';
import 'package:zxscanner/platform/capabilities.dart';
import 'package:zxscanner/platform/location.dart';
import 'package:zxscanner/platform/permissions.dart';
import 'package:zxscanner/ui/dropdown.dart';

import '../test/data/support.dart';
import '../test/support/fake_capabilities.dart';
import '../test/support/fake_location.dart';
import '../test/support/fake_permissions.dart';

Future<void> _loadFonts() async {
  for (final (String family, String file) in <(String, String)>[
    ('Sora', 'Sora.ttf'),
    ('Instrument Sans', 'InstrumentSans.ttf'),
    ('JetBrains Mono', 'JetBrainsMono.ttf'),
  ]) {
    final FontLoader loader = FontLoader(family)
      ..addFont(
        Future<ByteData>.value(
          ByteData.sublistView(File('assets/fonts/$file').readAsBytesSync()),
        ),
      );
    await loader.load();
  }
}

Future<void> _shot(
  WidgetTester tester,
  String name, {
  required Size size,
  String location = '/scan',
  ThemeMode mode = ThemeMode.light,
  bool highContrast = false,
  bool camera = true,
  AppLanguage language = AppLanguage.en,
  bool onboarded = true,
  Future<void> Function()? then,
}) async {
  tester.view
    ..physicalSize = size * 2
    ..devicePixelRatio = 2;
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(highContrast: highContrast);
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  final AppDatabase db = testDatabase();
  addTearDown(db.close);
  final ProviderContainer container = ProviderContainer(
    overrides: <Override>[
      databaseProvider.overrideWithValue(db),
      capabilitiesProvider.overrideWithValue(
        FakeCapabilities(startsOnCamera: camera, canScanScreenArea: !camera),
      ),
      // Settings › Privacy and lock shows Access as on the board.
      locationProvider.overrideWithValue(
        FakeLocation()..allowed = LocationAccess.denied,
      ),
      permissionsProvider.overrideWithValue(FakePermissions()),
    ],
  );
  addTearDown(container.dispose);
  container.read(themeModeProvider.notifier).choose(mode);
  container.read(languageProvider.notifier).choose(language);
  if (onboarded) {
    container.read(onboardedProvider.notifier).finish();
  }
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const ZxScannerApp(),
    ),
  );
  container.read(routerProvider).go(location);
  await tester.pumpAndSettle();
  await then?.call();
  await expectLater(
    find.byType(ZxScannerApp),
    matchesGoldenFile('../build/screens/$name.png'),
  );
}

void main() {
  setUpAll(_loadFonts);

  const Size phone = Size(390, 844);
  const Size tablet = Size(1194, 834);
  const Size desktop = Size(1280, 800);

  for (final ThemeMode mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
    final String m = mode.name;
    testWidgets(
      'phone scan $m',
      (WidgetTester t) => _shot(t, 'phone-scan-$m', size: phone, mode: mode),
    );
    testWidgets(
      'phone history $m',
      (WidgetTester t) => _shot(
        t,
        'phone-history-$m',
        size: phone,
        mode: mode,
        location: AppSection.history.path,
      ),
    );
    testWidgets(
      'components $m',
      (WidgetTester t) => _shot(
        t,
        'components-$m',
        size: const Size(390, 3300),
        mode: mode,
        location: componentsPath,
      ),
    );
    testWidgets(
      'tablet history $m',
      (WidgetTester t) => _shot(
        t,
        'tablet-history-$m',
        size: tablet,
        mode: mode,
        location: AppSection.history.path,
      ),
    );
    testWidgets(
      'desktop scan $m',
      (WidgetTester t) =>
          _shot(t, 'desktop-scan-$m', size: desktop, mode: mode, camera: false),
    );
  }
  testWidgets(
    'components high contrast',
    (WidgetTester t) => _shot(
      t,
      'components-hc',
      size: const Size(390, 3300),
      location: componentsPath,
      highContrast: true,
    ),
  );
  testWidgets(
    'dropdown open',
    (WidgetTester t) => _shot(
      t,
      'dropdown-open',
      size: const Size(390, 3300),
      location: componentsPath,
      then: () async {
        await t.tap(find.bySemanticsLabel('Folder'));
        await t.pumpAndSettle();
      },
    ),
  );
  for (final ThemeMode mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
    final String m = mode.name;
    for (final (String name, String location, double height)
        in <(String, String, double)>[
          ('settings', settingsPath, 1300),
          ('settings-formats', settingsFormatsPath, 844),
          ('settings-online', settingsOnlinePath, 844),
          ('settings-privacy', settingsPrivacyPath, 1100),
          ('settings-sync', settingsSyncPath, 844),
          ('settings-about', settingsAboutPath, 844),
          ('settings-whats-new', settingsWhatsNewPath, 844),
          ('history-export', historyTransferPath(), 1240),
          ('history-import', historyTransferPath(import: true), 980),
        ]) {
      testWidgets(
        '$name $m',
        (WidgetTester t) => _shot(
          t,
          '$name-$m',
          size: Size(390, height),
          mode: mode,
          location: location,
        ),
      );
    }
    for (final OnboardingStep step in OnboardingStep.values) {
      testWidgets(
        'onboarding ${step.name} $m',
        (WidgetTester t) => _shot(
          t,
          'onboarding-${step.name}-$m',
          size: phone,
          mode: mode,
          location: welcomePath,
          onboarded: false,
          then: () async {
            for (int i = 0; i < step.index; i++) {
              await t.tap(find.text('Continue'));
              await t.pumpAndSettle();
            }
          },
        ),
      );
    }
  }
  for (final AppLanguage l in <AppLanguage>[AppLanguage.ru, AppLanguage.hy]) {
    testWidgets(
      'settings ${l.name}',
      (WidgetTester t) => _shot(
        t,
        'settings-${l.name}',
        size: phone,
        location: settingsPath,
        language: l,
        then: () async {
          await t.tap(find.byType(ZxDropdown<AppLanguage>));
          await t.pumpAndSettle();
        },
      ),
    );
    testWidgets(
      'phone history ${l.name}',
      (WidgetTester t) => _shot(
        t,
        'phone-history-${l.name}',
        size: phone,
        location: AppSection.history.path,
        language: l,
      ),
    );
    testWidgets(
      'tablet history ${l.name}',
      (WidgetTester t) => _shot(
        t,
        'tablet-history-${l.name}',
        size: tablet,
        mode: ThemeMode.dark,
        location: AppSection.history.path,
        language: l,
      ),
    );
  }
}
