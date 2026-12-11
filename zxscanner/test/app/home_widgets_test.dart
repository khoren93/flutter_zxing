import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/features/settings/lock.dart';
import 'package:zxscanner/platform/home_widgets.dart';

import '../support/app.dart';

/// Home-screen widgets that keep every snapshot the app sends.
class FakeHomeWidgets implements HomeWidgets {
  final List<WidgetSnapshot> sent = <WidgetSnapshot>[];

  WidgetSnapshot? get last => sent.isEmpty ? null : sent.last;

  @override
  bool get supported => true;

  @override
  Future<void> update(WidgetSnapshot snapshot) async => sent.add(snapshot);
}

void main() {
  late FakeHomeWidgets widgets;

  Future<ProviderContainer> app(WidgetTester tester) {
    widgets = FakeHomeWidgets();
    return pumpApp(tester, homeWidgets: widgets);
  }

  /// Lets real and fake time run until [done], at most 2 seconds.
  Future<void> until(WidgetTester tester, bool Function() done) async {
    for (int i = 0; i < 200 && !done(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Stops the watches on My codes and History before the database closes.
  Future<void> closeApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    for (int i = 0; i < 4; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Future<CodeRow> add(ProviderContainer c, WidgetTester tester, NewCode code) =>
      tester
          .runAsync(() => c.read(historyProvider).add(code))
          .then((CodeRow? row) => row!);

  testWidgets('My codes and Recent reach the widgets, drawn by the app', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await app(tester);
    final CodeRow wifi = await add(
      c,
      tester,
      const NewCode(
        origin: CodeOrigin.created,
        format: 'qrCode',
        payload: 'WIFI:S:Studio 5G;T:WPA;P:secret;;',
        kind: 'wifi',
        title: 'Studio 5G',
      ),
    );
    await tester.runAsync(() => c.read(libraryProvider).addMyCode(wifi.id));
    for (int i = 0; i < 2; i++) {
      await add(
        c,
        tester,
        const NewCode(
          origin: CodeOrigin.camera,
          format: 'qrCode',
          payload: 'https://pub.dev',
          kind: 'url',
          title: 'pub.dev',
        ),
      );
    }
    await until(
      tester,
      () =>
          (widgets.last?.mine.isNotEmpty ?? false) &&
          (widgets.last?.recent.length ?? 0) == 2,
    );

    final WidgetSnapshot s = widgets.last!;
    expect(s.historyLocked, isFalse);
    final WidgetCode mine = s.mine.single;
    expect(mine.id, wifi.id);
    expect(mine.title, 'Studio 5G');
    expect(mine.subtitle, 'Wi‑Fi network');
    expect(mine.format, 'qrCode');
    // The fake maker's "picture" is the payload.
    expect(utf8.decode(mine.image!), 'WIFI:S:Studio 5G;T:WPA;P:secret;;');
    expect(mine.time, isNull);

    // Repeats fold into one entry, newest first.
    expect(s.recent.first.title, 'pub.dev');
    expect(s.recent.first.subtitle, 'Link ×2');
    expect(s.recent.first.time, isNotNull);
    expect(s.recent.last.id, wifi.id);
    await closeApp(tester);
  });

  testWidgets('the History lock empties Recent but keeps My codes', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await app(tester);
    final CodeRow card = await add(
      c,
      tester,
      const NewCode(
        origin: CodeOrigin.created,
        format: 'qrCode',
        payload: 'BEGIN:VCARD',
        kind: 'contact',
        title: 'My card',
      ),
    );
    await tester.runAsync(() => c.read(libraryProvider).addMyCode(card.id));
    await until(tester, () => widgets.last?.recent.isNotEmpty ?? false);

    c.read(lockSettingsProvider.notifier).setOn(true);
    await until(tester, () => widgets.last?.historyLocked ?? false);
    expect(widgets.last!.recent, isEmpty);
    expect(widgets.last!.mine.single.title, 'My card');

    // New scans stay out while it is locked.
    await add(
      c,
      tester,
      const NewCode(
        origin: CodeOrigin.camera,
        format: 'qrCode',
        payload: 'LOT-42',
      ),
    );
    final int before = widgets.sent.length;
    await until(tester, () => widgets.sent.length > before);
    expect(widgets.last!.historyLocked, isTrue);
    expect(widgets.last!.recent, isEmpty);

    c.read(lockSettingsProvider.notifier).setOn(false);
    await until(tester, () => !widgets.last!.historyLocked);
    expect(widgets.last!.recent.first.title, 'QR Code');
    await closeApp(tester);
  });

  testWidgets('no widgets, no snapshots', (WidgetTester tester) async {
    final ProviderContainer c = await pumpApp(tester);
    expect(c.read(homeWidgetsProvider).supported, isFalse);
    await closeApp(tester);
  });
}
