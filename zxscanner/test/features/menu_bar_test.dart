import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/features/settings/menu_bar.dart';
import 'package:zxscanner/platform/desktop_menu.dart';
import 'package:zxscanner/platform/login_item.dart';
import 'package:zxscanner/ui/controls.dart';

import '../support/app.dart';
import '../support/fake_capabilities.dart';

/// A computer's menu bar item that does nothing.
class _Menu extends NoDesktopMenu {
  @override
  bool get supported => true;
}

/// A login item that keeps [now] and records the switches.
class _Login implements LoginItem {
  _Login(this.now, {this.after});

  LoginItemState? now;

  /// What the system has after a switch on, when not plainly on.
  final LoginItemState? after;
  final List<bool> sets = <bool>[];
  int openedSettings = 0;

  @override
  Future<LoginItemState?> state() async => now;

  @override
  Future<LoginItemState> set({required bool on}) async {
    sets.add(on);
    return now = on ? (after ?? LoginItemState.on) : LoginItemState.off;
  }

  @override
  Future<void> openSystemSettings() async => openedSettings++;
}

Finder _switch(String label) => find.byWidgetPredicate(
  (Widget w) => w is ZxSwitch && w.semanticLabel == label,
);

void main() {
  Future<ProviderContainer> app(
    WidgetTester tester, {
    DesktopMenu? menu,
    LoginItem? login,
  }) async {
    final ProviderContainer c = await pumpApp(
      tester,
      size: const Size(1280, 1600),
      capabilities: FakeCapabilities(startsOnCamera: false),
      desktopMenu: menu ?? _Menu(),
      loginItem: login,
    );
    c.read(routerProvider).go(settingsPath);
    await tester.pumpAndSettle();
    return c;
  }

  /// Stops the menu's watch on History before the database closes.
  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    for (int i = 0; i < 4; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('macOS: the icon is on, and Open at login starts quietly', (
    WidgetTester tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    try {
      final _Login login = _Login(LoginItemState.off);
      final ProviderContainer c = await app(tester, login: login);
      expect(find.text('MENU BAR'), findsOneWidget);
      expect(
        find.text('Scan an area or the clipboard from it'),
        findsOneWidget,
      );
      expect(
        tester.widget<ZxSwitch>(_switch('Icon in the menu bar')).value,
        isTrue,
      );
      expect(find.text('Starts quietly in the menu bar'), findsOneWidget);

      await tap(tester, _switch('Open at login'));
      expect(login.sets, <bool>[true]);
      expect(tester.widget<ZxSwitch>(_switch('Open at login')).value, isTrue);

      // Without the icon, a launch at login opens the window.
      await tap(tester, _switch('Icon in the menu bar'));
      expect(c.read(menuBarIconProvider), isFalse);
      expect(find.text('Opens its window when you log in'), findsOneWidget);

      await tap(tester, _switch('Open at login'));
      expect(login.sets, <bool>[true, false]);
      await close(tester);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('macOS: waiting for approval leads to System Settings', (
    WidgetTester tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    try {
      final _Login login = _Login(
        LoginItemState.off,
        after: LoginItemState.needsApproval,
      );
      await app(tester, login: login);
      await tap(tester, _switch('Open at login'));
      const String approval = 'Allow it in System Settings › Login Items';
      expect(find.text(approval), findsOneWidget);
      await tap(tester, find.text(approval));
      expect(login.openedSettings, 1);
      await close(tester);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('Windows Store package: Windows turns it on', (
    WidgetTester tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    try {
      final _Login login = _Login(LoginItemState.bySystem);
      await app(tester, login: login);
      expect(find.text('TRAY'), findsOneWidget);
      expect(_switch('Icon in the tray'), findsOneWidget);
      expect(_switch('Open at login'), findsNothing);
      await tap(tester, find.text('Turn it on in Settings › Apps › Startup'));
      expect(login.openedSettings, 1);
      expect(login.sets, isEmpty);
      await close(tester);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('no Open at login where the system has none (macOS 12)', (
    WidgetTester tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    try {
      await app(tester, login: _Login(null));
      expect(_switch('Icon in the menu bar'), findsOneWidget);
      expect(find.text('Open at login'), findsNothing);
      await close(tester);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('phones have no menu bar section', (WidgetTester tester) async {
    await app(tester, menu: const NoDesktopMenu());
    expect(find.text('MENU BAR'), findsNothing);
    expect(find.text('TRAY'), findsNothing);
    await close(tester);
  });
}
