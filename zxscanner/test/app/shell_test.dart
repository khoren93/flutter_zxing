import 'dart:ui' show SemanticsRole;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/app/shell.dart';

import '../support/app.dart';
import '../support/fake_capabilities.dart';

/// The tab or side bar item called [label].
Finder section(String label) => find.bySemanticsLabel(label);

String path(ProviderContainer container) =>
    container.read(routerProvider).state.uri.path;

void main() {
  group('phone', () {
    testWidgets('opens on Scan with three tabs', (WidgetTester tester) async {
      final ProviderContainer container = await pumpApp(tester);

      expect(path(container), AppSection.scan.path);
      expect(find.text('camera preview'), findsOneWidget);
      expect(find.text('ZXScanner'), findsNothing, reason: 'no side bar');
      for (final String label in <String>['Scan', 'History', 'Create']) {
        expect(
          tester.getSemantics(section(label)).role,
          SemanticsRole.tab,
          reason: label,
        );
      }
    });

    testWidgets('the tabs open History and Create', (
      WidgetTester tester,
    ) async {
      final ProviderContainer container = await pumpApp(tester);

      await tester.tap(section('History'));
      await tester.pumpAndSettle();
      expect(path(container), AppSection.history.path);
      expect(find.text('History'), findsWidgets);

      await tester.tap(section('Create'));
      await tester.pumpAndSettle();
      expect(path(container), AppSection.create.path);
    });

    testWidgets('Settings opens from the top bar and goes back', (
      WidgetTester tester,
    ) async {
      final ProviderContainer container = await pumpApp(tester);

      await tester.tap(find.byType(SettingsButton));
      await tester.pumpAndSettle();
      expect(path(container), settingsPath);

      await tester.tap(
        find.byWidgetPredicate(
          (Widget w) => w is Tooltip && w.message == 'Back',
        ),
      );
      await tester.pumpAndSettle();
      expect(path(container), AppSection.scan.path);
    });

    testWidgets('a result opens by its route', (WidgetTester tester) async {
      final ProviderContainer container = await pumpApp(tester);

      container.read(routerProvider).go(resultPath('abc'));
      await tester.pumpAndSettle();
      expect(path(container), resultPath('abc'));
      // No such code in History.
      expect(find.text('This code is no longer in History.'), findsOneWidget);
    });
  });

  group('desktop', () {
    testWidgets('shows the side bar with Settings at its bottom', (
      WidgetTester tester,
    ) async {
      await pumpApp(
        tester,
        size: desktopSize,
        capabilities: FakeCapabilities(
          startsOnCamera: false,
          canScanScreenArea: true,
        ),
      );

      expect(find.text('ZXScanner'), findsOneWidget);
      expect(
        find.byType(SettingsButton),
        findsNothing,
        reason: 'in the side bar',
      );
      expect(section('Settings'), findsOneWidget);
      expect(
        find.text('Drop, paste, open files, screen area or webcam'),
        findsOneWidget,
      );
    });

    testWidgets('the side bar keeps each section where it was', (
      WidgetTester tester,
    ) async {
      final ProviderContainer container = await pumpApp(
        tester,
        size: desktopSize,
      );

      await tester.tap(section('History'));
      await tester.pumpAndSettle();
      expect(path(container), AppSection.history.path);

      await tester.tap(section('Scan'));
      await tester.pumpAndSettle();
      expect(path(container), AppSection.scan.path);
    });

    testWidgets('keyboard shortcuts open the sections and Settings', (
      WidgetTester tester,
    ) async {
      final ProviderContainer container = await pumpApp(
        tester,
        size: desktopSize,
      );
      // The test platform is Android: Ctrl.
      Future<void> press(LogicalKeyboardKey key) async {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(key);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();
      }

      await press(LogicalKeyboardKey.digit3);
      expect(path(container), AppSection.create.path);
      await press(LogicalKeyboardKey.digit2);
      expect(path(container), AppSection.history.path);
      await press(LogicalKeyboardKey.comma);
      expect(path(container), settingsPath);
    });
  });
}
