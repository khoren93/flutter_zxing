import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/features/scan/webcam_page.dart';
import 'package:zxscanner/features/settings/lock.dart';
import 'package:zxscanner/features/settings/menu_bar.dart';
import 'package:zxscanner/platform/desktop_menu.dart';

import '../support/app.dart';
import '../support/codes.dart';
import '../support/fake_capabilities.dart';
import '../support/fake_import.dart';
import '../support/fake_system_actions.dart';

/// A menu bar item that records what the app tells it.
class FakeDesktopMenu implements DesktopMenu {
  final StreamController<DesktopCommand> commandsIn =
      StreamController<DesktopCommand>.broadcast();
  final StreamController<String> openedIn =
      StreamController<String>.broadcast();
  final StreamController<String> mineIn = StreamController<String>.broadcast();
  DesktopMenuTexts? texts;

  /// Each call in order: `icon:true`, `show` and so on.
  final List<String> calls = <String>[];
  List<RecentCode> recent = <RecentCode>[];
  List<MenuCode> mine = <MenuCode>[];
  final List<(String, String, String?)> notes = <(String, String, String?)>[];

  @override
  bool get supported => true;

  @override
  Stream<DesktopCommand> get commands => commandsIn.stream;

  @override
  Stream<String> get opened => openedIn.stream;

  @override
  Stream<String> get mineOpened => mineIn.stream;

  @override
  Future<DesktopMenuStatus> show(DesktopMenuTexts texts) async {
    calls.add('show');
    this.texts = texts;
    return const DesktopMenuStatus(tray: true, keys: true);
  }

  @override
  Future<void> setIcon({required bool on}) async => calls.add('icon:$on');

  @override
  Future<void> setRecent(List<RecentCode> codes) async => recent = codes;

  @override
  Future<void> setMine(List<MenuCode> codes) async => mine = codes;

  @override
  Future<void> notify({
    required String title,
    required String body,
    String? codeId,
  }) async => notes.add((title, body, codeId));
}

void main() {
  late FakeDesktopMenu menu;
  late FakeSystemActions system;

  Future<ProviderContainer> app(WidgetTester tester, FakeScreenArea area) {
    menu = FakeDesktopMenu();
    system = FakeSystemActions();
    return pumpApp(
      tester,
      size: desktopSize,
      capabilities: FakeCapabilities(
        startsOnCamera: false,
        canScanScreenArea: true,
      ),
      screenArea: area,
      system: system,
      desktopMenu: menu,
      readers: FakeCodeReaders(
        images: <String, List<Barcode>>{
          'area': <Barcode>[qr('https://pub.dev'), qr('LOT-42')],
          'blank': <Barcode>[],
        },
      ),
    );
  }

  /// Lets real and fake time run until [done], at most 2 seconds.
  Future<void> until(WidgetTester tester, bool Function() done) async {
    for (int i = 0; i < 200 && !done(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
  }

  /// Stops the menu's watch on History before the database closes.
  Future<void> closeApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    for (int i = 0; i < 4; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Uint8List bytes(String name) => Uint8List.fromList(utf8.encode(name));

  testWidgets('Icon in the menu bar goes to the menu first and on change', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await app(tester, FakeScreenArea());
    // On by default, and sent before the menu shows: no flash of an icon
    // that is off.
    expect(menu.calls.take(2), <String>['icon:true', 'show']);
    c.read(menuBarIconProvider.notifier).setOn(on: false);
    await tester.pump();
    expect(menu.calls.last, 'icon:false');
    await closeApp(tester);
  });

  testWidgets('the recent codes fold repeats, as History does', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await app(tester, FakeScreenArea());
    await tester.runAsync(
      () => c.read(historyProvider).addAll(<NewCode>[
        const NewCode(
          origin: CodeOrigin.camera,
          format: 'qrCode',
          payload: 'a',
        ),
        for (int i = 0; i < 3; i++)
          const NewCode(
            origin: CodeOrigin.camera,
            format: 'qrCode',
            payload: 'b',
          ),
      ]),
    );
    await until(tester, () => menu.recent.length > 1);
    expect(
      <String>[for (final RecentCode r in menu.recent) r.text],
      <String>['b', 'a'],
    );
    await closeApp(tester);
  });

  testWidgets(
    'the macOS menu shows in the app language and lists recent codes',
    (WidgetTester tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      try {
        final ProviderContainer c = await app(tester, FakeScreenArea());
        expect(menu.texts?.scanArea, 'Scan Screen Area');
        expect(menu.texts?.settings, 'Settings…');
        expect(menu.texts?.scanAreaKeys, isNull);
        await tester.runAsync(
          () => c
              .read(historyProvider)
              .add(
                const NewCode(
                  origin: CodeOrigin.camera,
                  format: 'qrCode',
                  title: 'pub.dev',
                  payload: 'https://pub.dev',
                ),
              ),
        );
        await until(tester, () => menu.recent.isNotEmpty);
        expect(menu.recent.single.text, 'https://pub.dev');

        // The History lock keeps the recent codes out of the menu.
        c.read(lockSettingsProvider.notifier).setOn(true);
        await tester.pump();
        expect(menu.recent, isEmpty);
        c.read(lockSettingsProvider.notifier).setOn(false);
        await tester.pump();
        expect(menu.recent.single.text, 'https://pub.dev');
        await closeApp(tester);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    },
  );

  testWidgets('Scan Screen Area reads into History, copies and notifies', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await app(
      tester,
      FakeScreenArea(next: bytes('area')),
    );
    menu.commandsIn.add(DesktopCommand.screenArea);
    await until(tester, () => menu.notes.isNotEmpty);
    final List<CodeRow> rows =
        await tester.runAsync(() => c.read(historyProvider).list()) ??
        <CodeRow>[];
    expect(rows.length, 2);
    expect(rows.every((CodeRow r) => r.origin == CodeOrigin.screen), isTrue);
    expect(system.copied.single, 'https://pub.dev');
    final (String title, String body, String? id) = menu.notes.single;
    expect(title, 'pub.dev');
    expect(body, '2 codes saved to History · copied');
    expect(id, isNotNull);

    // The notification opens the code.
    menu.openedIn.add(id!);
    await tester.pumpAndSettle();
    expect(c.read(routerProvider).state.uri.path, '/result/$id');
    // An old notification is a way into History: it locks with it.
    expect(openedFromHistory(c.read(routerProvider).state.uri), isTrue);
    await closeApp(tester);
  });

  testWidgets('My codes are in the menu, also while History is locked', (
    WidgetTester tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    try {
      final ProviderContainer c = await app(tester, FakeScreenArea());
      expect(menu.texts?.myCodes, 'My Codes');
      final CodeRow row = await c
          .read(historyProvider)
          .add(
            const NewCode(
              origin: CodeOrigin.created,
              format: 'qrCode',
              title: 'Home Wi‑Fi',
              payload: 'WIFI:S:Home;T:WPA;P:secret;;',
            ),
          );
      await c.read(libraryProvider).addMyCode(row.id);
      final String id = row.id;
      await until(tester, () => menu.mine.isNotEmpty);
      expect(menu.mine.single.id, id);
      expect(menu.mine.single.title, 'Home Wi‑Fi');

      c.read(lockSettingsProvider.notifier).setOn(true);
      await tester.pump();
      expect(menu.mine, hasLength(1));
      c.read(lockSettingsProvider.notifier).setOn(false);

      // A click opens it full screen.
      menu.mineIn.add(id);
      await tester.pumpAndSettle();
      expect(c.read(routerProvider).state.uri.path, myCodePath(id));
      await closeApp(tester);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('Settings in the menu opens the settings', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await app(tester, FakeScreenArea());
    menu.commandsIn.add(DesktopCommand.settings);
    await tester.pumpAndSettle();
    expect(c.read(routerProvider).state.uri.path, '/settings');
    await closeApp(tester);
  });

  testWidgets('Webcam in the menu opens over a page outside the sections', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await app(tester, FakeScreenArea());
    menu.commandsIn.add(DesktopCommand.settings);
    await tester.pumpAndSettle();
    menu.commandsIn.add(DesktopCommand.webcam);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(c.read(routerProvider).state.uri.path, webcamPath);
    expect(find.byType(WebcamPage), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('the tray of Windows gets its texts and the Ctrl+Alt keys', (
    WidgetTester tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    try {
      await app(tester, FakeScreenArea());
      expect(menu.texts?.scanArea, 'Scan an area of the screen');
      expect(menu.texts?.recent, 'Recent · click to copy');
      expect(menu.texts?.myCodes, 'My codes');
      expect(menu.texts?.quit, 'Quit');
      expect(menu.texts?.scanAreaKeys, 'Ctrl+Alt+S');
      expect(menu.texts?.clipboardKeys, 'Ctrl+Alt+V');
      await closeApp(tester);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('nothing found says so', (WidgetTester tester) async {
    await app(tester, FakeScreenArea(next: bytes('blank')));
    menu.commandsIn.add(DesktopCommand.screenArea);
    await until(tester, () => menu.notes.isNotEmpty);
    expect(menu.notes.single.$1, 'No code found');
    expect(system.copied, isEmpty);
    await closeApp(tester);
  });
}
