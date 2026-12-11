import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zxscanner/app/preferences.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/data/settings.dart';
import 'package:zxscanner/features/import/sources_sheet.dart';
import 'package:zxscanner/features/onboarding/onboarding_page.dart';
import 'package:zxscanner/features/scan/camera_hold.dart';
import 'package:zxscanner/ui/buttons.dart';

import '../support/app.dart';
import '../support/fake_capabilities.dart';
import '../support/fake_scanners.dart';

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

  testWidgets('Not now offers photos and files on Scan, the camera closed '
      'until started', (WidgetTester tester) async {
    final FakeScanners scanners = FakeScanners();
    final ProviderContainer container = await pumpApp(
      tester,
      onboarded: false,
      scanners: scanners,
    );
    for (int i = 0; i < 2; i++) {
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Not now: use photos and files'));
    await tester.pumpAndSettle();
    expect(_path(container), AppSection.scan.path);
    expect(find.byType(ImportSourcesSheet), findsOneWidget);
    expect(container.read(cameraHeldProvider), isTrue);
    // No scanner, so no camera and no camera prompt.
    expect(scanners.controller, isNull);

    // The sheet closed, Scan asks before it opens the camera.
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(find.byType(ImportSourcesSheet), findsNothing);
    expect(find.text('Let ZXScanner use the camera'), findsOneWidget);
    expect(find.text('Or read a code from'), findsOneWidget);
    await tester.tap(find.text('Photo or file'));
    await tester.pumpAndSettle();
    expect(find.byType(ImportSourcesSheet), findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(scanners.controller, isNull);

    await tester.tap(find.text('Allow camera'));
    await tester.pumpAndSettle();
    expect(container.read(cameraHeldProvider), isFalse);
    expect(find.byType(CameraHeld), findsNothing);
    expect(scanners.controller, isNotNull);
  });

  testWidgets('the held camera is kept for the next launch', (
    WidgetTester tester,
  ) async {
    final ProviderContainer container = await pumpApp(tester);
    expect(find.byType(CameraHeld), findsNothing);
    container.read(cameraHeldProvider.notifier).hold();
    await tester.pumpAndSettle();
    expect(find.byType(CameraHeld), findsOneWidget);
    expect(container.read(settingsStoreProvider)['cameraHeld'], isTrue);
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
