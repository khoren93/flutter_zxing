import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/features/settings/lock.dart';
import 'package:zxscanner/platform/home_widgets.dart';
import 'package:zxscanner/platform/system_search.dart';

import '../support/app.dart';
import '../support/fake_system_surfaces.dart';

void main() {
  late FakeHomeWidgets widgets;
  late FakeSystemSearch search;

  Future<ProviderContainer> app(
    WidgetTester tester, {
    WidgetNeeds needs = const WidgetNeeds(recent: 4),
  }) {
    widgets = FakeHomeWidgets(needs: needs);
    search = FakeSystemSearch();
    return pumpApp(tester, homeWidgets: widgets, search: search);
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

  /// A Wi‑Fi network in My codes and a link scanned twice.
  Future<CodeRow> fill(ProviderContainer c, WidgetTester tester) async {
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
    return wifi;
  }

  testWidgets('My codes and Recent reach the widgets, History reaches '
      "Spotlight, in the app's language", (WidgetTester tester) async {
    final ProviderContainer c = await app(tester);
    final CodeRow wifi = await fill(c, tester);
    await until(
      tester,
      () =>
          (widgets.last?.mine.isNotEmpty ?? false) &&
          (widgets.last?.recent.length ?? 0) == 2 &&
          search.indexed.length == 2,
    );

    final WidgetSnapshot s = widgets.last!;
    expect(s.historyLocked, isFalse);
    final WidgetCode mine = s.mine.single;
    expect(mine.id, wifi.id);
    expect(mine.title, 'Studio 5G');
    expect(mine.subtitle, 'Wi‑Fi network');
    // The fake maker's "picture" is the payload.
    expect(utf8.decode(mine.image!), 'WIFI:S:Studio 5G;T:WPA;P:secret;;');
    expect(s.recent.first.title, 'pub.dev');
    expect(s.recent.first.subtitle, 'Link ×2');
    expect(s.recent.last.id, wifi.id);

    expect(
      search.indexed.values.map((SearchEntry e) => e.title),
      unorderedEquals(<String>['Studio 5G', 'pub.dev']),
    );
    // A Wi‑Fi password is never indexed.
    expect(search.indexed[wifi.id]!.description, 'Wi‑Fi network · QR Code');
    await closeApp(tester);
  });

  testWidgets('the History lock withholds Recent and Spotlight, and keeps '
      'My codes', (WidgetTester tester) async {
    final ProviderContainer c = await app(tester);
    await fill(c, tester);
    await until(
      tester,
      () =>
          (widgets.last?.recent.isNotEmpty ?? false) &&
          search.indexed.isNotEmpty,
    );

    c.read(lockSettingsProvider.notifier).setOn(true);
    await until(
      tester,
      () => (widgets.last?.historyLocked ?? false) && search.indexed.isEmpty,
    );
    expect(widgets.last!.recent, isEmpty);
    expect(widgets.last!.mine.single.title, 'Studio 5G');
    expect(widgets.last!.mine.single.image, isNotNull);
    expect(search.calls.last, 'removeAll');

    c.read(lockSettingsProvider.notifier).setOn(false);
    await until(
      tester,
      () => !widgets.last!.historyLocked && search.indexed.isNotEmpty,
    );
    expect(widgets.last!.recent, hasLength(2));
    expect(search.indexed, hasLength(2));
    await closeApp(tester);
  });

  testWidgets('widgets that show no History get My codes, locked or not', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await app(
      tester,
      needs: const WidgetNeeds(mine: 4, drawn: 2),
    );
    await fill(c, tester);
    await until(tester, () => widgets.last?.mine.isNotEmpty ?? false);
    expect(widgets.last!.recent, isEmpty);

    c.read(lockSettingsProvider.notifier).setOn(true);
    await until(tester, () => widgets.last!.historyLocked);
    expect(widgets.last!.mine.single.title, 'Studio 5G');
    await closeApp(tester);
  });

  testWidgets('no widgets and no search, nothing fed', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    expect(c.read(homeWidgetsProvider).supported, isFalse);
    expect(c.read(systemSearchProvider).supported, isFalse);
    await closeApp(tester);
  });
}
