import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';

import '../support/app.dart';
import '../support/fake_capabilities.dart';

void main() {
  group('phone', () {
    testWidgets('opens on Scan with the tab bar', (WidgetTester tester) async {
      await pumpApp(tester);

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
      expect(find.widgetWithText(AppBar, 'Scan'), findsOneWidget);
      expect(find.text('Camera'), findsOneWidget);
    });

    testWidgets('the tabs open History and Create', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);

      await tester.tap(find.widgetWithText(NavigationDestination, 'History'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'History'), findsOneWidget);

      await tester.tap(find.widgetWithText(NavigationDestination, 'Create'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Create'), findsOneWidget);
    });

    testWidgets('Settings opens from the top bar and goes back', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Settings'), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Scan'), findsOneWidget);
    });

    testWidgets('a result opens by its route', (WidgetTester tester) async {
      final ProviderContainer container = await pumpApp(tester);

      container.read(routerProvider).go(resultPath('abc'));
      await tester.pumpAndSettle();
      expect(find.text('Result abc'), findsOneWidget);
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

      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.byTooltip('Settings'), findsOneWidget);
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

      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      expect(
        container.read(routerProvider).state.uri.path,
        AppSection.history.path,
      );

      await tester.tap(find.text('Scan').first);
      await tester.pumpAndSettle();
      expect(
        container.read(routerProvider).state.uri.path,
        AppSection.scan.path,
      );
    });
  });
}
