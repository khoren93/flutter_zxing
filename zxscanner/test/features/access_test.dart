import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/features/settings/settings_scaffold.dart';
import 'package:zxscanner/platform/location.dart';
import 'package:zxscanner/platform/permissions.dart';
import 'package:zxscanner/ui/controls.dart';
import 'package:zxscanner/ui/surfaces.dart';

import '../support/app.dart';
import '../support/fake_capabilities.dart';
import '../support/fake_location.dart';
import '../support/fake_permissions.dart';

/// The row of Access titled [title].
Finder _row(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(ZxRow));

/// The value the row [title] shows.
void _expectValue(String title, String value) => expect(
  find.descendant(of: _row(title), matching: find.text(value)),
  findsOneWidget,
  reason: '$title: $value',
);

/// Scrolls to [finder] and taps it.
Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Closes the app so drift's stream timers run out.
Future<void> _end(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  for (int i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// Settings › Privacy and lock on fake permissions.
Future<ProviderContainer> _privacy(
  WidgetTester tester, {
  required FakeLocation location,
  required FakePermissions permissions,
  FakeCapabilities? capabilities,
  Size size = phoneSize,
}) async {
  final ProviderContainer container = await pumpApp(
    tester,
    size: size,
    location: location,
    permissions: permissions,
    capabilities: capabilities,
  );
  container.read(routerProvider).go(settingsPrivacyPath);
  await tester.pumpAndSettle();
  return container;
}

void main() {
  testWidgets('Access shows each permission without asking, and opens the '
      "system's settings", (WidgetTester tester) async {
    final FakeLocation location = FakeLocation()
      ..allowed = LocationAccess.denied;
    final FakePermissions permissions = FakePermissions(
      photosPermit: Permit.notAllowed,
    );
    final FakeCapabilities capabilities = FakeCapabilities();
    await _privacy(
      tester,
      location: location,
      permissions: permissions,
      capabilities: capabilities,
    );
    expect(find.text('ACCESS'), findsOneWidget);
    _expectValue('Camera', 'Allowed');
    _expectValue('Photos', 'Not allowed');
    _expectValue('Location', 'Not asked');
    expect(find.text('Asked only when Save the place is on'), findsOneWidget);
    expect(location.questions, 0, reason: 'reading never asks');

    await _tap(tester, _row('Camera'));
    expect(capabilities.cameraSettingsOpened, 1);
    await _tap(tester, _row('Photos'));
    expect(permissions.photoSettingsOpened, 1);
    // Not asked yet: the system's settings have nothing to change.
    expect(
      find.descendant(
        of: _row('Location'),
        matching: find.byType(ExternalMark),
      ),
      findsNothing,
    );
    await _tap(tester, _row('Location'));
    expect(location.settingsOpened, isEmpty);
    expect(location.questions, 0);
    await _end(tester);
  });

  testWidgets('Access reads again when the app comes back and when Save the '
      'place asks', (WidgetTester tester) async {
    final FakeLocation location = FakeLocation()
      ..allowed = LocationAccess.deniedForever
      ..answer = LocationAccess.allowed;
    final FakePermissions permissions = FakePermissions(
      cameraPermit: Permit.notAllowed,
      photosPermit: Permit.notNeeded,
    );
    await _privacy(tester, location: location, permissions: permissions);
    _expectValue('Camera', 'Not allowed');
    _expectValue('Photos', 'Not needed');
    expect(find.text('The app sees only the photos you pick'), findsOneWidget);
    _expectValue('Location', 'Not allowed');
    await _tap(tester, _row('Location'));
    expect(location.settingsOpened, <LocationAccess>[
      LocationAccess.deniedForever,
    ]);

    // Allowed in the system's settings meanwhile.
    permissions.cameraPermit = Permit.allowed;
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    _expectValue('Camera', 'Allowed');

    // Save the place asks, and Access shows the answer.
    final Finder place = find.byWidgetPredicate(
      (Widget w) => w is ZxSwitch && w.semanticLabel == 'Save the place',
    );
    await _tap(tester, place);
    expect(location.questions, 1);
    _expectValue('Location', 'Allowed');
    await _end(tester);
  });

  testWidgets('a desktop shows only what it has', (WidgetTester tester) async {
    final FakeLocation location = FakeLocation()
      ..allowed = LocationAccess.unavailable;
    await _privacy(
      tester,
      size: desktopSize,
      location: location,
      permissions: FakePermissions(photosPermit: null),
      capabilities: FakeCapabilities(
        startsOnCamera: false,
        canPickPhotos: false,
        canOpenCameraSettings: false,
      ),
    );
    _expectValue('Camera', 'Allowed');
    expect(
      find.descendant(of: _row('Camera'), matching: find.byType(ExternalMark)),
      findsNothing,
      reason: 'no settings page for the camera here',
    );
    expect(_row('Photos'), findsNothing);
    expect(_row('Location'), findsNothing);
    await _end(tester);
  });

  testWidgets('without any permission to show, Access is not there', (
    WidgetTester tester,
  ) async {
    final FakeLocation location = FakeLocation()
      ..allowed = LocationAccess.unavailable;
    await _privacy(
      tester,
      location: location,
      permissions: FakePermissions(cameraPermit: null, photosPermit: null),
    );
    expect(find.text('ACCESS'), findsNothing);
    await _end(tester);
  });
}
