import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zxscanner/app/preferences.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/features/import/sources_sheet.dart';
import 'package:zxscanner/features/onboarding/onboarding_page.dart';
import 'package:zxscanner/ui/buttons.dart';

import '../support/app.dart';
import '../support/fake_capabilities.dart';

String _path(ProviderContainer container) =>
    container.read(routerProvider).state.uri.path;

void main() {
  testWidgets('the first run walks through three steps to the camera', (
    WidgetTester tester,
  ) async {
    final ProviderContainer container = await pumpApp(tester, onboarded: false);
    expect(_path(container), welcomePath);
    expect(find.text('Scan and make any code'), findsOneWidget);
    expect(find.bySemanticsLabel('Step 1 of 3'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Your codes are yours'), findsOneWidget);
    expect(find.text('Nothing is tracked'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Not now: use photos and files'), findsOneWidget);
    // The last step has no Skip: both ways end it.
    expect(find.text('Skip'), findsNothing);

    // The title says it too: tap the button.
    await tester.tap(find.widgetWithText(ZxButton, 'Allow the camera'));
    await tester.pumpAndSettle();
    expect(_path(container), AppSection.scan.path);
    expect(container.read(onboardedProvider), isTrue);
    expect(find.byType(OnboardingPage), findsNothing);
  });

  testWidgets('Skip ends it at once, and it never comes back', (
    WidgetTester tester,
  ) async {
    final ProviderContainer container = await pumpApp(tester, onboarded: false);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(_path(container), AppSection.scan.path);
    expect(container.read(onboardedProvider), isTrue);

    container.read(routerProvider).go(welcomePath);
    await tester.pumpAndSettle();
    expect(_path(container), AppSection.scan.path);
  });

  testWidgets('Not now offers photos and files on Scan', (
    WidgetTester tester,
  ) async {
    final ProviderContainer container = await pumpApp(tester, onboarded: false);
    for (int i = 0; i < 2; i++) {
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Not now: use photos and files'));
    await tester.pumpAndSettle();
    expect(_path(container), AppSection.scan.path);
    expect(find.byType(ImportSourcesSheet), findsOneWidget);
  });

  testWidgets('without a camera to start on, two steps and Start', (
    WidgetTester tester,
  ) async {
    final ProviderContainer container = await pumpApp(
      tester,
      size: desktopSize,
      capabilities: FakeCapabilities(startsOnCamera: false),
      onboarded: false,
    );
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Step 2 of 2'), findsOneWidget);
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(_path(container), AppSection.scan.path);
    expect(container.read(onboardedProvider), isTrue);
  });
}
