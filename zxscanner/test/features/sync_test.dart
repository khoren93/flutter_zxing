import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/data/settings.dart';
import 'package:zxscanner/data/sync/sync_format.dart';
import 'package:zxscanner/features/settings/privacy.dart';
import 'package:zxscanner/features/settings/sync.dart';
import 'package:zxscanner/platform/sync/sync_services.dart';
import 'package:zxscanner/ui/controls.dart';

import '../support/app.dart';
import '../support/fake_sync_services.dart';

/// Lets the database and the fake storage answer, then the frames settle.
Future<void> _settle(WidgetTester tester) async {
  for (int i = 0; i < 6; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// Closes the app so drift's stream timers run out.
Future<void> _end(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await _settle(tester);
}

/// The app on Settings › Sync.
Future<ProviderContainer> _sync(
  WidgetTester tester,
  FakeSyncServices services,
) async {
  final ProviderContainer container = await pumpApp(
    tester,
    size: const Size(390, 1200),
    sync: services,
  );
  container.read(routerProvider).go(settingsSyncPath);
  await tester.pumpAndSettle();
  return container;
}

void main() {
  testWidgets('a build without a client id says so and sends nothing', (
    WidgetTester tester,
  ) async {
    final FakeSyncServices services = FakeSyncServices(setUp: <SyncPlace>{});
    final ProviderContainer container = await pumpApp(
      tester,
      size: const Size(390, 1400),
      sync: services,
    );
    container.read(routerProvider).go(settingsPath);
    await tester.pumpAndSettle();
    // Off by default.
    expect(find.text('Sync'), findsOneWidget);
    expect(find.text('Off'), findsOneWidget);

    await tester.tap(find.text('Sync'));
    await tester.pumpAndSettle();
    expect(find.text('Keep History on all your devices'), findsOneWidget);
    expect(find.text('Not set up in this build'), findsOneWidget);
    // What goes where is shown before anything is turned on.
    expect(
      find.textContaining('hidden folder of your Google Drive'),
      findsOneWidget,
    );

    await tester.tap(find.text('Turn on sync'));
    await _settle(tester);
    expect(services.signIns, 0);
    expect(services.store_.writes, 0);
    expect(container.read(syncProvider).on, isFalse);
    await _end(tester);
  });

  testWidgets('turning on signs in, syncs, and shows what happened', (
    WidgetTester tester,
  ) async {
    final FakeSyncServices services = FakeSyncServices();
    final ProviderContainer container = await _sync(tester, services);
    await tester.runAsync(
      () => container
          .read(historyProvider)
          .add(
            const NewCode(
              origin: CodeOrigin.camera,
              format: 'qrCode',
              payload: 'https://example.com',
            ),
          ),
    );

    await tester.tap(find.text('Turn on sync'));
    await _settle(tester);
    expect(services.signIns, 1);
    expect(services.interactive, isTrue);
    expect(services.store_.files, hasLength(1));
    final SyncSettings sync = container.read(syncProvider);
    expect(sync.on, isTrue);
    expect(sync.problem, isNull);

    expect(find.text('Last sync: just now'), findsOneWidget);
    expect(find.text('1 code in Google Drive'), findsOneWidget);
    expect(find.text('user@example.com'), findsOneWidget);
    expect(find.text('Android · this device'), findsOneWidget);

    // Sync now runs again; nothing new is written.
    await tester.tap(find.text('Sync now'));
    await _settle(tester);
    expect(services.store_.files, hasLength(1));

    container.read(routerProvider).go(settingsPath);
    await tester.pumpAndSettle();
    expect(find.text('Google Drive'), findsOneWidget);
    await _end(tester);
  });

  testWidgets('an error shows with a way to try again', (
    WidgetTester tester,
  ) async {
    final FakeSyncServices services = FakeSyncServices();
    final ProviderContainer container = await _sync(tester, services);
    services.store_.failing = SyncProblem.offline;
    await tester.tap(find.text('Turn on sync'));
    await _settle(tester);
    expect(find.text('Google Drive could not be reached'), findsOneWidget);
    expect(find.text('Not synced yet'), findsOneWidget);

    services.store_.failing = SyncProblem.signedOut;
    await tester.tap(find.text('Try again'));
    await _settle(tester);
    expect(find.text('Sign in again to sync'), findsOneWidget);

    services.store_.failing = null;
    await tester.tap(find.text('Sign in'));
    await _settle(tester);
    expect(services.signIns, 2);
    expect(container.read(syncProvider).problem, isNull);
    expect(find.text('Last sync: just now'), findsOneWidget);
    await _end(tester);
  });

  testWidgets('a password store that fails asks to sign in again', (
    WidgetTester tester,
  ) async {
    final FakeSyncServices services = FakeSyncServices();
    final ProviderContainer container = await _sync(tester, services);
    services.store_.failing = SyncProblem.secretStore;
    await tester.tap(find.text('Turn on sync'));
    await _settle(tester);
    expect(
      find.textContaining('password store could not keep the sign-in'),
      findsOneWidget,
    );

    services.store_.failing = null;
    await tester.tap(find.text('Sign in'));
    await _settle(tester);
    expect(services.signIns, 2);
    expect(container.read(syncProvider).problem, isNull);
    await _end(tester);
  });

  testWidgets('a cancelled sign-in leaves sync off', (
    WidgetTester tester,
  ) async {
    final FakeSyncServices services = FakeSyncServices()..account = null;
    final ProviderContainer container = await _sync(tester, services);
    await tester.tap(find.text('Turn on sync'));
    await _settle(tester);
    expect(services.signIns, 1);
    expect(container.read(syncProvider).on, isFalse);
    expect(find.text('Turn on sync'), findsOneWidget);
    await _end(tester);
  });

  testWidgets('sign out and turn off stop syncing', (
    WidgetTester tester,
  ) async {
    final FakeSyncServices services = FakeSyncServices();
    final ProviderContainer container = await _sync(tester, services);
    await tester.tap(find.text('Turn on sync'));
    await _settle(tester);

    await tester.tap(find.text('Turn off sync'));
    await tester.pumpAndSettle();
    expect(container.read(syncProvider).on, isFalse);
    // The account stays for next time.
    expect(container.read(syncProvider).account, 'user@example.com');
    expect(services.signOuts, 0);

    await tester.tap(find.text('Turn on sync'));
    await _settle(tester);
    await tester.tap(find.text('Sign out'));
    await _settle(tester);
    expect(services.signOuts, 1);
    expect(container.read(syncProvider).on, isFalse);
    expect(container.read(syncProvider).account, isNull);
    expect(find.text('Keep History on all your devices'), findsOneWidget);
    await _end(tester);
  });

  testWidgets('Apple devices choose between iCloud and Google Drive', (
    WidgetTester tester,
  ) async {
    final FakeSyncServices services = FakeSyncServices(
      places: const <SyncPlace>[SyncPlace.iCloud, SyncPlace.drive],
    );
    final ProviderContainer container = await _sync(tester, services);
    bool chosen(String place) => tester
        .widget<ZxRadio>(
          find.descendant(
            of: find
                .ancestor(of: find.text(place), matching: find.byType(Row))
                .first,
            matching: find.byType(ZxRadio),
          ),
        )
        .value;

    // iCloud comes first, but without a container Google Drive is chosen.
    expect(find.text('Not set up in this build'), findsOneWidget);
    expect(chosen('Google Drive'), isTrue);

    await tester.tap(find.text('iCloud'));
    await tester.pumpAndSettle();
    expect(chosen('iCloud'), isTrue);
    expect(
      find.textContaining("ZXScanner's own space in your iCloud"),
      findsOneWidget,
    );
    await tester.tap(find.text('Turn on sync'));
    await _settle(tester);
    expect(services.signIns, 0);

    await tester.tap(find.text('Google Drive'));
    await tester.pumpAndSettle();
    expect(chosen('Google Drive'), isTrue);
    expect(container.read(syncPlaceProvider), SyncPlace.drive);

    await tester.tap(find.text('Turn on sync'));
    await _settle(tester);
    expect(container.read(syncProvider).on, isTrue);
    expect(container.read(syncProvider).place, SyncPlace.drive);
    await _end(tester);
  });

  testWidgets('sync at launch does not ask to sign in', (
    WidgetTester tester,
  ) async {
    final FakeSyncServices services = FakeSyncServices();
    final ProviderContainer container = await _sync(tester, services);
    await tester.tap(find.text('Turn on sync'));
    await _settle(tester);

    await tester.runAsync(
      () => container.read(syncProvider.notifier).syncOnLaunch(),
    );
    expect(services.interactive, isFalse);
    // The engine's marks are kept for the next sync.
    expect(
      container.read(settingsStoreProvider)['sync.journal'],
      isA<Map<String, Object?>>(),
    );
    await _end(tester);
  });

  testWidgets('coming back syncs quietly, not twice within minutes', (
    WidgetTester tester,
  ) async {
    final FakeSyncServices services = FakeSyncServices();
    final ProviderContainer container = await _sync(tester, services);
    await tester.tap(find.text('Turn on sync'));
    await _settle(tester);
    final SyncNotifier sync = container.read(syncProvider.notifier);

    services.interactive = null;
    await tester.runAsync(sync.syncQuietly);
    expect(services.interactive, isNull, reason: 'just synced');

    final DateTime later = DateTime.now().add(
      SyncNotifier.quietGap + const Duration(seconds: 1),
    );
    await tester.runAsync(
      () => withClock(Clock.fixed(later), sync.syncQuietly),
    );
    expect(services.interactive, isFalse);
    await _end(tester);
  });

  testWidgets('synced History is kept until the user deletes codes', (
    WidgetTester tester,
  ) async {
    final FakeSyncServices services = FakeSyncServices();
    final ProviderContainer container = await _sync(tester, services);
    final PrivacyNotifier privacy = container.read(privacyProvider.notifier);
    await tester.runAsync(() => privacy.setKeep(Retention.month));
    // A code from long ago.
    await tester.runAsync(() async {
      await container
          .read(historyProvider)
          .add(
            const NewCode(
              origin: CodeOrigin.camera,
              format: 'qrCode',
              payload: 'old',
            ),
          );
      await container
          .read(databaseProvider)
          .customUpdate('UPDATE codes SET created_at = 0');
    });

    await tester.tap(find.text('Turn on sync'));
    await _settle(tester);
    expect(container.read(privacyProvider).keep, Retention.forever);

    // Even a period chosen before does not delete synced codes.
    await tester.runAsync(() => privacy.setKeep(Retention.month));
    expect(await tester.runAsync(privacy.sweep), 0);
    expect(
      await tester.runAsync(
        () =>
            container.read(historyProvider).countEntries(const HistoryFilter()),
      ),
      1,
    );

    container.read(routerProvider).go(settingsPrivacyPath);
    await _settle(tester);
    expect(
      find.text('Sync is on: codes stay until you delete them'),
      findsOneWidget,
    );
    await _end(tester);
  });
}
