import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/data/settings.dart';
import 'package:zxscanner/features/history/history_lock.dart';
import 'package:zxscanner/features/history/history_page.dart';
import 'package:zxscanner/features/result/result_page.dart';
import 'package:zxscanner/features/settings/lock.dart';
import 'package:zxscanner/features/transfer/transfer_page.dart';
import 'package:zxscanner/platform/device_lock.dart';
import 'package:zxscanner/ui/controls.dart';
import 'package:zxscanner/ui/dropdown.dart';

import '../support/app.dart';
import '../support/fake_capabilities.dart';
import '../support/fake_device_lock.dart';

/// Lets the database answer, then the frames settle.
Future<void> _settle(WidgetTester tester) async {
  for (int i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// Closes the app so drift's stream timers run out.
Future<void> _end(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 6));
  await tester.pumpWidget(const SizedBox());
  await _settle(tester);
}

/// The app with the History lock [on], and one code in History.
Future<ProviderContainer> _app(
  WidgetTester tester,
  FakeDeviceLock lock, {
  bool on = true,
  Size size = phoneSize,
}) async {
  final ProviderContainer container = await pumpApp(
    tester,
    size: size,
    capabilities: FakeCapabilities(startsOnCamera: false),
    deviceLock: lock,
  );
  await tester.runAsync(
    () => container
        .read(historyProvider)
        .add(
          const NewCode(
            origin: CodeOrigin.camera,
            format: 'qrCode',
            payload: 'secret',
            title: 'secret',
          ),
        ),
  );
  if (on) {
    container.read(lockSettingsProvider.notifier).setOn(true);
  }
  return container;
}

Future<void> _go(
  WidgetTester tester,
  ProviderContainer container,
  String location,
) async {
  container.read(routerProvider).go(location);
  await _settle(tester);
}

/// The app goes to the background for [away], then comes back.
Future<void> _away(WidgetTester tester, Duration away) async {
  const <AppLifecycleState>[
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ].forEach(tester.binding.handleAppLifecycleStateChanged);
  await tester.pump(away);
  const <AppLifecycleState>[
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ].forEach(tester.binding.handleAppLifecycleStateChanged);
  await _settle(tester);
}

/// The switch of the row [label].
Finder _switch(String label) => find.byWidgetPredicate(
  (Widget w) => w is ZxSwitch && w.semanticLabel == label,
);

final Finder _lockScreen = find.text('History is locked');

void main() {
  testWidgets('History asks at once, and a cancel keeps it locked', (
    WidgetTester tester,
  ) async {
    final FakeDeviceLock lock = FakeDeviceLock();
    final ProviderContainer container = await _app(tester, lock);
    await _go(tester, container, AppSection.history.path);

    expect(_lockScreen, findsOneWidget);
    expect(find.byType(HistoryPage), findsNothing);
    expect(find.text('secret'), findsNothing);
    expect(lock.asked, 1, reason: 'the prompt opens by itself');
    expect(lock.lastTexts?.reason, 'Unlock to see your History');
    expect(find.text('Unlock with Face ID'), findsOneWidget);
    expect(find.text('Use the device passcode'), findsOneWidget);

    lock.answer = UnlockResult.unlocked;
    await tester.tap(find.text('Unlock with Face ID'));
    await _settle(tester);
    expect(lock.asked, 2);
    expect(_lockScreen, findsNothing);
    expect(find.byType(HistoryPage), findsOneWidget);
    expect(find.text('secret'), findsWidgets);
    await _end(tester);
  });

  testWidgets('a face not recognised says so and stays locked', (
    WidgetTester tester,
  ) async {
    final FakeDeviceLock lock = FakeDeviceLock(
      lockMethod: LockMethod.fingerprint,
      answer: UnlockResult.failed,
    );
    final ProviderContainer container = await _app(tester, lock);
    await _go(tester, container, AppSection.history.path);
    expect(find.text('Not recognised. Try again.'), findsOneWidget);
    expect(find.text('Unlock with fingerprint'), findsOneWidget);

    lock.answer = UnlockResult.lockedOut;
    await tester.tap(find.text('Unlock with fingerprint'));
    await _settle(tester);
    expect(
      find.text('Too many tries. Unlock the device, then try again.'),
      findsOneWidget,
    );
    expect(_lockScreen, findsOneWidget);
    expect(find.byType(HistoryPage), findsNothing);
    await _end(tester);
  });

  testWidgets('History locks again after a minute away, not sooner', (
    WidgetTester tester,
  ) async {
    final FakeDeviceLock lock = FakeDeviceLock(answer: UnlockResult.unlocked);
    final ProviderContainer container = await _app(tester, lock);
    await _go(tester, container, AppSection.history.path);
    expect(find.byType(HistoryPage), findsOneWidget);
    expect(lock.asked, 1);

    lock.answer = UnlockResult.cancelled;
    await _away(tester, const Duration(seconds: 20));
    expect(find.byType(HistoryPage), findsOneWidget);
    expect(container.read(historyLockedProvider), isFalse);

    await _away(tester, const Duration(minutes: 2));
    expect(container.read(historyLockedProvider), isTrue);
    expect(_lockScreen, findsOneWidget);
    expect(find.byType(HistoryPage), findsNothing);
    expect(lock.asked, 2, reason: 'the prompt opens again');
    await _end(tester);
  });

  testWidgets('"Immediately" locks as soon as the app is left', (
    WidgetTester tester,
  ) async {
    final FakeDeviceLock lock = FakeDeviceLock(answer: UnlockResult.unlocked);
    final ProviderContainer container = await _app(tester, lock);
    container
        .read(lockSettingsProvider.notifier)
        .setAfter(LockAfter.immediately);
    await _go(tester, container, AppSection.history.path);
    expect(find.byType(HistoryPage), findsOneWidget);

    lock.answer = UnlockResult.cancelled;
    await _away(tester, const Duration(seconds: 1));
    expect(_lockScreen, findsOneWidget);
    await _end(tester);
  });

  testWidgets('a code opened from History locks with it; Scan does not', (
    WidgetTester tester,
  ) async {
    final FakeDeviceLock lock = FakeDeviceLock(answer: UnlockResult.unlocked);
    final ProviderContainer container = await _app(tester, lock);
    await _go(tester, container, AppSection.history.path);
    await tester.tap(find.text('secret').first);
    await _settle(tester);
    expect(find.byType(ResultPage), findsOneWidget);
    expect(openedFromHistory(container.read(routerProvider).state.uri), isTrue);

    lock.answer = UnlockResult.cancelled;
    await _away(tester, const Duration(minutes: 5));
    expect(find.byType(ResultPage), findsNothing);
    expect(_lockScreen, findsOneWidget);
    // The lock screen of a page has a way back.
    expect(find.bySemanticsLabel('Back'), findsOneWidget);

    // The same code opened from elsewhere (a scan) is not locked.
    final String id = (await tester.runAsync(
      container.read(historyProvider).list,
    ))!.single.id;
    container.read(routerProvider).go(AppSection.scan.path);
    await _settle(tester);
    await _go(tester, container, resultPath(id));
    expect(find.byType(ResultPage), findsOneWidget);
    expect(find.byType(LockScreen), findsNothing);
    await _end(tester);
  });

  testWidgets('links from outside to a code or a batch lock with History', (
    WidgetTester tester,
  ) async {
    final FakeDeviceLock lock = FakeDeviceLock();
    final ProviderContainer container = await _app(tester, lock);
    final String id = (await tester.runAsync(
      container.read(historyProvider).list,
    ))!.single.id;
    await _go(tester, container, 'zxscanner://result/$id');
    expect(find.byType(ResultPage), findsNothing);
    expect(_lockScreen, findsOneWidget);

    await _go(tester, container, 'zxscanner://batch/f1');
    expect(_lockScreen, findsOneWidget);
    await _end(tester);
  });

  testWidgets('the app switcher shows the app covered while locked', (
    WidgetTester tester,
  ) async {
    final FakeDeviceLock lock = FakeDeviceLock(answer: UnlockResult.unlocked);
    final ProviderContainer container = await _app(tester, lock);
    expect(container.read(hideInSwitcherProvider), isTrue);
    await _go(tester, container, settingsPrivacyPath);
    final Finder hide = _switch('Hide in the app switcher');
    await tester.ensureVisible(hide);
    await tester.tap(hide);
    await _settle(tester);
    expect(container.read(hideInSwitcherProvider), isFalse);

    container.read(lockSettingsProvider.notifier)
      ..setHideInSwitcher(true)
      ..setOn(false);
    expect(container.read(hideInSwitcherProvider), isFalse, reason: 'off');
    await _settle(tester);
    expect(_switch('Hide in the app switcher'), findsNothing);
    await _end(tester);
  });

  testWidgets('export is behind the lock, also from Settings', (
    WidgetTester tester,
  ) async {
    final FakeDeviceLock lock = FakeDeviceLock();
    final ProviderContainer container = await _app(tester, lock);
    await _go(tester, container, settingsPath);
    unawaited(container.read(routerProvider).push(historyTransferPath()));
    await _settle(tester);
    expect(find.byType(TransferPage), findsNothing);
    expect(_lockScreen, findsOneWidget);

    lock.answer = UnlockResult.unlocked;
    await tester.tap(find.text('Unlock with Face ID'));
    await _settle(tester);
    expect(find.byType(TransferPage), findsOneWidget);
    await _end(tester);
  });

  testWidgets('the side bar hides the folders while History is locked', (
    WidgetTester tester,
  ) async {
    final FakeDeviceLock lock = FakeDeviceLock();
    final ProviderContainer container = await _app(
      tester,
      lock,
      on: false,
      size: desktopSize,
    );
    await tester.runAsync(
      () => container.read(historyProvider).addFolder('Private trip'),
    );
    container.read(lockSettingsProvider.notifier).setOn(true);
    await _go(tester, container, AppSection.history.path);
    expect(_lockScreen, findsOneWidget);
    expect(find.text('Private trip'), findsNothing);

    lock.answer = UnlockResult.unlocked;
    await tester.tap(find.text('Unlock with Face ID'));
    await _settle(tester);
    expect(find.text('Private trip'), findsWidgets);
    await _end(tester);
  });

  testWidgets('a locked History is cleared only by its owner', (
    WidgetTester tester,
  ) async {
    final FakeDeviceLock lock = FakeDeviceLock();
    final ProviderContainer container = await _app(tester, lock);
    await _go(tester, container, settingsPrivacyPath);
    Future<void> clear() async {
      final Finder button = find.text('Clear History');
      // Built only once the page scrolls near it.
      await tester.dragUntilVisible(
        button,
        find.byType(ListView).last,
        const Offset(0, -200),
      );
      // Into the middle of the page: its end is under the tab bar.
      await Scrollable.ensureVisible(tester.element(button), alignment: 0.5);
      await tester.pump();
      await tester.tap(button);
      await _settle(tester);
      await tester.tap(find.text('Clear'));
      await _settle(tester);
    }

    lock.answer = UnlockResult.cancelled;
    await clear();
    expect(
      await tester.runAsync(container.read(historyProvider).list),
      hasLength(1),
      reason: 'the prompt was cancelled',
    );

    lock.answer = UnlockResult.unlocked;
    await clear();
    expect(
      await tester.runAsync(container.read(historyProvider).list),
      isEmpty,
    );
    await _end(tester);
  });

  testWidgets('turning the lock on asks first and is kept', (
    WidgetTester tester,
  ) async {
    final FakeDeviceLock lock = FakeDeviceLock();
    final ProviderContainer container = await _app(
      tester,
      lock,
      on: false,
      size: const Size(390, 1400),
    );
    await _go(tester, container, settingsPrivacyPath);
    expect(find.text('Privacy and lock'), findsOneWidget);
    expect(
      find.text('With Face ID. Scanning works without it'),
      findsOneWidget,
    );
    expect(find.byType(ZxDropdown<LockAfter>), findsNothing);

    // Cancelled: the lock stays off.
    await tester.tap(_switch('Lock History'));
    await _settle(tester);
    expect(lock.asked, 1);
    expect(container.read(lockSettingsProvider).on, isFalse);

    lock.answer = UnlockResult.unlocked;
    await tester.tap(_switch('Lock History'));
    await _settle(tester);
    expect(container.read(lockSettingsProvider).on, isTrue);
    expect(container.read(historyLockedProvider), isFalse);
    expect(tester.widget<ZxSwitch>(_switch('Lock History')).value, isTrue);
    expect(find.text('1 minute'), findsOneWidget);

    await tester.tap(find.byType(ZxDropdown<LockAfter>));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(CompositedTransformFollower),
        matching: find.text('5 minutes'),
      ),
    );
    await tester.pumpAndSettle();
    expect(container.read(lockSettingsProvider).after, LockAfter.minutes5);
    await tester.runAsync(container.read(settingsStoreProvider).flush);
    expect(container.read(settingsStoreProvider)['lock'], <String, Object?>{
      'on': true,
      'after': 'minutes5',
      'hideInSwitcher': true,
    });

    // The main page says whether History is open.
    await _go(tester, container, settingsPath);
    expect(find.text('Unlocked'), findsOneWidget);
    await _end(tester);
  });

  testWidgets('turning the lock off while locked asks first', (
    WidgetTester tester,
  ) async {
    final FakeDeviceLock lock = FakeDeviceLock();
    final ProviderContainer container = await _app(
      tester,
      lock,
      size: const Size(390, 1400),
    );
    await _go(tester, container, settingsPath);
    expect(find.text('Locked'), findsOneWidget);
    await _go(tester, container, settingsPrivacyPath);
    await tester.tap(_switch('Lock History'));
    await _settle(tester);
    expect(lock.asked, 1);
    expect(container.read(lockSettingsProvider).on, isTrue);

    lock.answer = UnlockResult.unlocked;
    await tester.tap(_switch('Lock History'));
    await _settle(tester);
    expect(container.read(lockSettingsProvider).on, isFalse);
    await _end(tester);
  });

  testWidgets('without a lock on the system, Settings says it is not there', (
    WidgetTester tester,
  ) async {
    final FakeDeviceLock lock = FakeDeviceLock(supported: false);
    // Saved on elsewhere: History still opens, as nothing can unlock it.
    final ProviderContainer container = await _app(
      tester,
      lock,
      size: const Size(390, 1400),
    );
    await _go(tester, container, settingsPrivacyPath);
    expect(find.text('Not available on this system'), findsOneWidget);
    final ZxSwitch toggle = tester.widget<ZxSwitch>(_switch('Lock History'));
    expect(toggle.value, isFalse);
    expect(toggle.onChanged, isNull);
    expect(find.byType(ZxDropdown<LockAfter>), findsNothing);

    await _go(tester, container, AppSection.history.path);
    expect(find.byType(HistoryPage), findsOneWidget);
    expect(_lockScreen, findsNothing);
    expect(lock.asked, 0);
    await _end(tester);
  });

  testWidgets('a device without a screen lock asks to set one', (
    WidgetTester tester,
  ) async {
    final FakeDeviceLock lock = FakeDeviceLock()..lockMethod = null;
    final ProviderContainer container = await _app(
      tester,
      lock,
      on: false,
      size: const Size(390, 1400),
    );
    await _go(tester, container, settingsPrivacyPath);
    expect(
      find.text('Set a screen lock on this device to use it'),
      findsOneWidget,
    );
    expect(tester.widget<ZxSwitch>(_switch('Lock History')).onChanged, isNull);
    await _end(tester);
  });

  test('the lock settings read back what they saved', () {
    final LockSettingsNotifier n = LockSettingsNotifier();
    const LockSettings s = LockSettings(on: true, after: LockAfter.hour);
    expect(n.decode(n.encode(s)), s);
    expect(n.decode(<String, Object?>{'after': 'nope'}), const LockSettings());
  });
}
