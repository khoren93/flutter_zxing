// Renders History with sample codes into build/screens/, to compare with
// the boards ZxsHistory*. Not part of `flutter test`:
//
//   flutter test test_screens --update-goldens
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/app.dart';
import 'package:zxscanner/app/preferences.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/features/history/history_page.dart';
import 'package:zxscanner/features/history/history_state.dart';
import 'package:zxscanner/features/history/note_sheet.dart';
import 'package:zxscanner/features/settings/privacy.dart';
import 'package:zxscanner/platform/capabilities.dart';
import 'package:zxscanner/ui/controls.dart';

import '../test/support/fake_capabilities.dart';

Future<void> _loadFonts() async {
  for (final (String family, String file) in <(String, String)>[
    ('Sora', 'Sora.ttf'),
    ('Instrument Sans', 'InstrumentSans.ttf'),
    ('JetBrains Mono', 'JetBrainsMono.ttf'),
  ]) {
    final FontLoader loader = FontLoader(family)
      ..addFont(
        Future<ByteData>.value(
          ByteData.sublistView(File('assets/fonts/$file').readAsBytesSync()),
        ),
      );
    await loader.load();
  }
}

/// The codes of the boards, added at the times they show.
Future<AppDatabase> _sample() async {
  final DateTime now = DateTime.now();
  final DateTime today = DateTime(now.year, now.month, now.day);
  DateTime at = today;
  final AppDatabase db = AppDatabase(NativeDatabase.memory(), clock: () => at);
  final HistoryRepository h = HistoryRepository(db);
  Future<CodeRow> add(
    DateTime when,
    String payload,
    String title,
    String kind, {
    String format = 'qrCode',
    CodeOrigin origin = CodeOrigin.camera,
    String? note,
  }) {
    at = when;
    return h.add(
      NewCode(
        origin: origin,
        format: format,
        payload: payload,
        kind: kind,
        title: title,
        note: note,
      ),
    );
  }

  final DateTime yesterday = today.subtract(const Duration(days: 1));
  final FolderRow work = await h.addFolder('Work');
  await h.addFolder('Home');
  final FolderRow receipts = await h.addFolder('Receipts');
  await add(
    yesterday.add(const Duration(hours: 7, minutes: 55)),
    'M1OHANYAN/LILIT EABC123 EVNCDGAF 0221',
    'EVN → CDG · 0221',
    'boardingPass',
    format: 'pdf417',
  );
  await add(
    yesterday.add(const Duration(hours: 16, minutes: 2)),
    'WIFI:T:WPA;S:Home Wi-Fi;P:secret;;',
    'Home Wi‑Fi',
    'wifi',
    origin: CodeOrigin.created,
  );
  final CodeRow lilit = await add(
    yesterday.add(const Duration(hours: 18, minutes: 30)),
    'BEGIN:VCARD\nFN:Lilit Ohanyan\nEND:VCARD',
    'Lilit Ohanyan',
    'contact',
    note: 'Product designer · Lagoon Studio',
  );
  for (final int m in <int>[0, 3, 8]) {
    final CodeRow ean = await add(
      today.add(Duration(hours: 11, minutes: m)),
      '5901234123457',
      '5901234123457',
      'product',
      format: 'ean13',
    );
    await h.moveToFolder(<String>[ean.id], receipts.id);
  }
  final CodeRow studio = await add(
    today.add(const Duration(hours: 14, minutes: 5)),
    'WIFI:T:WPA;S:Studio 5G;P:secret;;',
    'Studio 5G',
    'wifi',
    note: 'Office guest network',
  );
  final CodeRow pub = await add(
    today.add(const Duration(hours: 14, minutes: 22)),
    'https://pub.dev/packages/flutter_zxing',
    'pub.dev',
    'url',
  );
  await h.edit(pub.id, favourite: true, folderId: Value<String?>(work.id));
  await h.edit(studio.id, folderId: Value<String?>(work.id));
  final TagRow office = await h.tag('office');
  final TagRow guest = await h.tag('guest');
  await h.setTags(studio.id, <String>{office.id, guest.id});
  await h.setTags(lilit.id, <String>{office.id});
  return db;
}

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  required Size size,
  required ThemeMode mode,
  bool empty = false,
}) async {
  tester.view
    ..physicalSize = size * 2
    ..devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final AppDatabase db = empty
      ? AppDatabase(NativeDatabase.memory())
      : (await tester.runAsync(_sample))!;
  final ProviderContainer container = ProviderContainer(
    overrides: <Override>[
      databaseProvider.overrideWithValue(db),
      capabilitiesProvider.overrideWithValue(
        FakeCapabilities(startsOnCamera: false),
      ),
    ],
  );
  addTearDown(container.dispose);
  container.read(themeModeProvider.notifier).choose(mode);
  container.read(privacyProvider.notifier).setPlace(true);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const ZxScannerApp(),
    ),
  );
  container.read(routerProvider).go(AppSection.history.path);
  await _settle(tester);
  return container;
}

/// Lets the database answer, then the frames settle.
Future<void> _settle(WidgetTester tester) async {
  for (int i = 0; i < 6; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }
}

Future<void> _shot(WidgetTester tester, String name) => expectLater(
  find.byType(ZxScannerApp),
  matchesGoldenFile('../build/screens/$name.png'),
);

void main() {
  setUpAll(_loadFonts);

  const Size phone = Size(390, 844);
  const Size desktop = Size(1280, 800);

  for (final ThemeMode mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
    final String m = mode.name;
    testWidgets('history list $m', (WidgetTester t) async {
      await _pump(t, size: phone, mode: mode);
      await _shot(t, 'history-list-$m');
    });
    testWidgets('history search $m', (WidgetTester t) async {
      final ProviderContainer c = await _pump(t, size: phone, mode: mode);
      c
          .read(historyQueryProvider.notifier)
          .update((HistoryQuery q) => q.copyWith(text: 'office'));
      await _settle(t);
      await _shot(t, 'history-search-$m');
    });
    testWidgets('history filters $m', (WidgetTester t) async {
      await _pump(t, size: phone, mode: mode);
      await t.tap(find.byType(FiltersButton));
      await _settle(t);
      await _shot(t, 'history-filters-$m');
    });
    testWidgets('history note $m', (WidgetTester t) async {
      final ProviderContainer c = await _pump(t, size: phone, mode: mode);
      // The Studio 5G code of the sample.
      final String id = (await t.runAsync(
        () => c
            .read(historyProvider)
            .entries(const HistoryFilter(query: 'Studio')),
      ))!.first.id;
      showCodeNoteSheet(t.element(find.byType(HistoryPage)), id).ignore();
      await _settle(t);
      await _shot(t, 'history-note-$m');
      // Drift closes the streams of the sheet on a timer.
      await t.pumpWidget(const SizedBox());
      await _settle(t);
    });
    testWidgets('history select $m', (WidgetTester t) async {
      await _pump(t, size: phone, mode: mode);
      await t.tap(find.text('Select'));
      await _settle(t);
      await t.tap(find.text('pub.dev'));
      await t.tap(find.text('5901234123457'));
      await _settle(t);
      await _shot(t, 'history-select-$m');
    });
    testWidgets('history folders $m', (WidgetTester t) async {
      final ProviderContainer c = await _pump(t, size: phone, mode: mode);
      c.read(routerProvider).go(historyFoldersPath);
      await _settle(t);
      await _shot(t, 'history-folders-$m');
    });
    testWidgets('history empty $m', (WidgetTester t) async {
      await _pump(t, size: phone, mode: mode, empty: true);
      await _shot(t, 'history-empty-$m');
    });
    testWidgets('history no match $m', (WidgetTester t) async {
      final ProviderContainer c = await _pump(t, size: phone, mode: mode);
      c
          .read(historyQueryProvider.notifier)
          .set(
            const HistoryQuery(
              text: 'invoice 2025',
              kinds: <String>{'url'},
              when: HistoryWhen.week,
            ),
          );
      await _settle(t);
      await _shot(t, 'history-nomatch-$m');
    });
    testWidgets('history desktop $m', (WidgetTester t) async {
      await _pump(t, size: desktop, mode: mode);
      await t.tap(find.byType(ZxCheck).first);
      await _settle(t);
      await _shot(t, 'history-desktop-$m');
    });
  }
}
