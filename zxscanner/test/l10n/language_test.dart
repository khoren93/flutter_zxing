import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/preferences.dart';
import 'package:zxscanner/app/shell.dart';
import 'package:zxscanner/features/settings/settings_page.dart';
import 'package:zxscanner/ui/dropdown.dart';
import 'package:zxscanner/ui/theme.dart';

import '../support/app.dart';

/// Picks [label] in the language menu of Settings.
Future<void> _pick(WidgetTester tester, String label) async {
  await tester.tap(find.byType(ZxDropdown<AppLanguage>));
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(
      of: find.byType(CompositedTransformFollower),
      matching: find.text(label),
    ),
  );
  await tester.pumpAndSettle();
}

/// The texts the library's scanner would show here.
ScannerLocalizations _scanner(WidgetTester tester) =>
    ScannerLocalizations.of(tester.element(find.byType(SettingsPage)));

void main() {
  testWidgets('the language changes at once, without a restart', (
    WidgetTester tester,
  ) async {
    final ProviderContainer container = await pumpApp(tester);
    await tester.tap(find.byType(SettingsButton));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('System · English'), findsOneWidget);

    await _pick(tester, 'Русский');
    expect(container.read(languageProvider), AppLanguage.ru);
    expect(find.text('Настройки'), findsOneWidget);
    expect(find.text('ОФОРМЛЕНИЕ'), findsOneWidget);
    expect(_scanner(tester).localeName, 'ru');
    // The canvas fonts write Latin only: Cyrillic gets the system font.
    expect(
      ZxTheme.of(tester.element(find.byType(SettingsPage)))
          .text
          .body
          .fontFamily,
      isNull,
    );

    await _pick(tester, 'Հայերեն');
    expect(find.text('Կարգավորումներ'), findsOneWidget);
    expect(find.text('Լեզու'), findsOneWidget);
    // The library has no Armenian yet: its scanner speaks English (C0-06).
    expect(_scanner(tester).localeName, 'en');

    await _pick(tester, 'Ինչպես համակարգում · English');
    expect(container.read(languageProvider), AppLanguage.system);
    expect(find.text('Settings'), findsOneWidget);
    expect(
      ZxTheme.of(tester.element(find.byType(SettingsPage)))
          .text
          .body
          .fontFamily,
      'Instrument Sans',
    );
  });

  testWidgets('the sections are named in the chosen language', (
    WidgetTester tester,
  ) async {
    final ProviderContainer container = await pumpApp(tester);
    container.read(languageProvider.notifier).choose(AppLanguage.ru);
    await tester.pumpAndSettle();
    expect(find.text('Скан'), findsOneWidget);
    expect(find.text('История'), findsOneWidget);
    expect(find.text('Создать'), findsOneWidget);

    container.read(languageProvider.notifier).choose(AppLanguage.hy);
    await tester.pumpAndSettle();
    expect(find.text('Պատմություն'), findsOneWidget);
    expect(find.text('Ստեղծել'), findsOneWidget);
  });

  testWidgets('a system language the app lacks gives English', (
    WidgetTester tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const <Locale>[
      Locale('ja', 'JP'),
    ];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await pumpApp(tester);
    expect(find.text('History'), findsOneWidget);
  });

  testWidgets('the system language is followed', (WidgetTester tester) async {
    tester.platformDispatcher.localesTestValue = const <Locale>[
      Locale('hy', 'AM'),
    ];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await pumpApp(tester);
    expect(find.text('Պատմություն'), findsOneWidget);
  });
}
