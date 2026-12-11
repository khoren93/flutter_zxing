import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/features/history/filters_sheet.dart';
import 'package:zxscanner/features/history/history_page.dart';
import 'package:zxscanner/features/history/history_row.dart';
import 'package:zxscanner/features/history/history_state.dart';
import 'package:zxscanner/features/history/note_sheet.dart';
import 'package:zxscanner/features/settings/privacy.dart';
import 'package:zxscanner/ui/controls.dart';
import 'package:zxscanner/ui/dropdown.dart';

import '../support/app.dart';
import '../support/fake_capabilities.dart';

String _path(ProviderContainer container) =>
    container.read(routerProvider).state.uri.path;

/// Lets the database answer, then the frames settle.
Future<void> _settle(WidgetTester tester) async {
  for (int i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// Closes the app so drift's stream timers and the snack bar run out.
Future<void> _end(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 6));
  await tester.pumpWidget(const SizedBox());
  await _settle(tester);
}

/// The app on History with the codes [seed] adds.
Future<ProviderContainer> _history(
  WidgetTester tester, {
  Size size = phoneSize,
  Future<void> Function(HistoryRepository h)? seed,
}) async {
  final ProviderContainer container = await pumpApp(
    tester,
    size: size,
    capabilities: FakeCapabilities(startsOnCamera: false),
  );
  if (seed != null) {
    await tester.runAsync(() => seed(container.read(historyProvider)));
  }
  container.read(routerProvider).go(AppSection.history.path);
  await _settle(tester);
  return container;
}

NewCode _code(
  String payload, {
  String kind = 'text',
  String format = 'qrCode',
  CodeOrigin origin = CodeOrigin.camera,
  String? note,
  String? title,
}) => NewCode(
  origin: origin,
  format: format,
  payload: payload,
  kind: kind,
  title: title ?? payload,
  note: note,
);

/// Three kinds of codes, one scanned three times.
Future<void> _sample(HistoryRepository h) async {
  await h.add(_code('https://pub.dev', kind: 'url', title: 'pub.dev'));
  for (int i = 0; i < 3; i++) {
    await h.add(_code('5901234123457', kind: 'product', format: 'ean13'));
  }
  await h.add(_code('Studio 5G', kind: 'wifi', note: 'Office guest network'));
  await h.add(
    _code(
      'WIFI:S:Home;;',
      kind: 'wifi',
      title: 'Home',
      origin: CodeOrigin.created,
    ),
  );
}

/// A saved batch "Shelf A" of A-1 (twice) and B-2, and pub.dev outside
/// it; the batch's folder.
Future<FolderRow> _batch(HistoryRepository h) async {
  await h.add(_code('https://pub.dev', kind: 'url', title: 'pub.dev'));
  final FolderRow shelf = await h.addFolder('Shelf A', batch: true);
  await h.addAll(<NewCode>[
    for (final String text in <String>['A-1', 'B-2', 'A-1'])
      NewCode(
        origin: CodeOrigin.camera,
        format: 'code128',
        payload: text,
        title: text,
        folderId: shelf.id,
      ),
  ]);
  return shelf;
}

Finder _row(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(HistoryRow));

HistoryPageState _page(WidgetTester tester) =>
    tester.state<HistoryPageState>(find.byType(HistoryPage));

void main() {
  group('the list', () {
    testWidgets('folds repeats, marks created codes and opens a code', (
      WidgetTester tester,
    ) async {
      final ProviderContainer container = await _history(tester, seed: _sample);
      expect(find.byType(HistoryRow), findsNWidgets(4));
      expect(find.byType(DayHeading), findsOneWidget);
      expect(find.text('×3'), findsOneWidget);
      expect(find.byType(CreatedMark), findsOneWidget);
      expect(find.text('Office guest network'), findsOneWidget);

      await tester.tap(find.text('pub.dev'));
      await _settle(tester);
      expect(_path(container), startsWith('/result/'));
      await _end(tester);
    });

    testWidgets('an empty History offers to scan or create', (
      WidgetTester tester,
    ) async {
      final ProviderContainer container = await _history(tester);
      expect(find.text('Nothing here yet'), findsOneWidget);
      await tester.tap(find.text('Scan a code'));
      await _settle(tester);
      expect(_path(container), AppSection.scan.path);
      await _end(tester);
    });

    testWidgets('reads 10 000 codes a page at a time', (
      WidgetTester tester,
    ) async {
      await _history(
        tester,
        seed: (HistoryRepository h) => h.addAll(<NewCode>[
          for (int i = 0; i < 10000; i++) _code('code $i'),
        ]),
      );
      expect(_page(tester).feed!.count, 10000);
      expect(_page(tester).feed!.loadedPages, <int>[0]);

      await tester.drag(find.byType(HistoryRow).first, const Offset(0, -6000));
      await _settle(tester);
      final List<int> pages = _page(tester).feed!.loadedPages.toList();
      expect(pages.length, lessThan(5));
      expect(pages, isNot(<int>[0]));
      await _end(tester);
    });
  });

  group('search and filters', () {
    testWidgets('search finds a note and marks the match', (
      WidgetTester tester,
    ) async {
      await _history(tester, seed: _sample);
      await tester.enterText(find.byType(EditableText), 'office');
      await tester.pump(const Duration(milliseconds: 200));
      await _settle(tester);
      expect(find.byType(HistoryRow), findsOneWidget);
      expect(find.text('Studio 5G', findRichText: true), findsOneWidget);
      expect(find.text('Office guest network', findRichText: true), findsOne);

      await tester.enterText(find.byType(EditableText), 'invoice');
      await tester.pump(const Duration(milliseconds: 200));
      await _settle(tester);
      expect(find.text('No codes match “invoice”'), findsOneWidget);
      await _end(tester);
    });

    testWidgets('the filters sheet counts and shows the codes of a kind', (
      WidgetTester tester,
    ) async {
      await _history(tester, seed: _sample);
      await tester.tap(find.byType(FiltersButton));
      await _settle(tester);
      expect(find.text('Show 4 codes'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(FiltersSheet),
          matching: find.textContaining('network'),
        ),
      );
      await _settle(tester);
      expect(find.text('Show 2 codes'), findsOneWidget);
      await tester.tap(find.text('Show 2 codes'));
      await _settle(tester);
      expect(find.byType(HistoryRow), findsNWidgets(2));
      expect(find.text('pub.dev'), findsNothing);
      await _end(tester);
    });

    test('picked days filter from the first midnight to the next', () {
      final HistoryFilter f = HistoryQuery(
        when: HistoryWhen.range,
        range: DateTimeRange(
          start: DateTime(2026, 12, 1, 15),
          end: DateTime(2026, 12, 7),
        ),
      ).filter(DateTime(2026, 12, 12));
      expect(f.since, DateTime(2026, 12));
      expect(f.before, DateTime(2026, 12, 8));
      final HistoryFilter none = const HistoryQuery(when: HistoryWhen.range)
          .filter(DateTime(2026, 12, 12));
      expect(none.since, isNull);
      expect(none.before, isNull);
    });

    testWidgets('Pick dates asks for the days, Change dates again', (
      WidgetTester tester,
    ) async {
      // Wider than a phone: the test font's square letters overflow the
      // picker's header at phone width.
      await _history(tester, size: const Size(700, 1000), seed: _sample);
      await tester.tap(find.byType(FiltersButton));
      await _settle(tester);
      await tester.tap(find.bySemanticsLabel('When').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pick dates…').last);
      await tester.pumpAndSettle();
      expect(find.byType(DateRangePickerDialog), findsOneWidget);

      Navigator.of(
        tester.element(find.byType(DateRangePickerDialog)),
      ).pop(DateTimeRange(start: DateTime(2020), end: DateTime(2020, 1, 31)));
      await _settle(tester);
      expect(find.text('No codes'), findsOneWidget);
      expect(find.text('Jan 1, 2020 – Jan 31, 2020'), findsOneWidget);

      await tester.tap(find.text('Change dates'));
      await tester.pumpAndSettle();
      // The test database's clock is 6 December 2026.
      Navigator.of(tester.element(find.byType(DateRangePickerDialog))).pop(
        DateTimeRange(start: DateTime(2026, 12), end: DateTime(2026, 12, 7)),
      );
      await _settle(tester);
      expect(find.text('Show 4 codes'), findsOneWidget);
      await tester.tap(find.text('Show 4 codes'));
      await _settle(tester);
      expect(find.byType(HistoryRow), findsNWidgets(4));
      await _end(tester);
    });

    testWidgets('a quick chip shows favourites only', (
      WidgetTester tester,
    ) async {
      await _history(
        tester,
        seed: (HistoryRepository h) async {
          final CodeRow a = await h.add(_code('a'));
          await h.add(_code('b'));
          await h.setFavourite(<String>[a.id], true);
        },
      );
      await tester.tap(find.text('Favourites'));
      await _settle(tester);
      expect(find.byType(HistoryRow), findsOneWidget);
      expect(find.text('a'), findsOneWidget);
      await _end(tester);
    });
  });

  group('swipes', () {
    testWidgets('left deletes with its repeats, and Undo brings it back', (
      WidgetTester tester,
    ) async {
      final ProviderContainer container = await _history(tester, seed: _sample);
      await tester.fling(_row('5901234123457'), const Offset(-300, 0), 1500);
      await _settle(tester);
      expect(find.text('5901234123457'), findsNothing);
      expect(find.text('5901234123457 deleted'), findsOneWidget);
      final HistoryRepository h = container.read(historyProvider);
      expect(
        await tester.runAsync(() => h.list(const HistoryFilter(query: '590'))),
        isEmpty,
      );

      await tester.tap(find.text('Undo'));
      await _settle(tester);
      expect(find.text('5901234123457'), findsOneWidget);
      expect(
        await tester.runAsync(() => h.list(const HistoryFilter(query: '590'))),
        hasLength(3),
      );
      await _end(tester);
    });

    testWidgets('right adds to favourites', (WidgetTester tester) async {
      final ProviderContainer container = await _history(tester, seed: _sample);
      await tester.drag(_row('pub.dev'), const Offset(200, 0));
      await _settle(tester);
      final List<HistoryEntry>? entries = await tester.runAsync(
        () => container
            .read(historyProvider)
            .entries(const HistoryFilter(favouritesOnly: true)),
      );
      expect(entries!.single.code.title, 'pub.dev');
      expect(
        find.descendant(
          of: _row('pub.dev'),
          matching: find.byType(FavouriteStar),
        ),
        findsOneWidget,
      );
      await _end(tester);
    });
  });

  group('selecting', () {
    testWidgets('moves the codes chosen to a folder', (
      WidgetTester tester,
    ) async {
      final ProviderContainer container = await _history(
        tester,
        seed: (HistoryRepository h) async {
          await _sample(h);
          await h.addFolder('Work');
        },
      );
      await tester.tap(find.text('Select'));
      await _settle(tester);
      await tester.tap(find.text('pub.dev'));
      await tester.tap(find.text('5901234123457'));
      await tester.pump();
      expect(find.text('2 selected'), findsOneWidget);

      await tester.tap(find.text('Move'));
      await _settle(tester);
      await tester.tap(find.text('Work').last);
      await _settle(tester);
      final List<HistoryEntry>? entries = await tester.runAsync(
        () => container.read(historyProvider).entries(const HistoryFilter()),
      );
      expect(
        <String?, String?>{
          for (final HistoryEntry e in entries!) e.code.title: e.folderName,
        },
        <String?, String?>{
          'Home': null,
          'Studio 5G': null,
          '5901234123457': 'Work',
          'pub.dev': 'Work',
        },
      );
      expect(find.text('2 selected'), findsNothing, reason: 'selection ends');
      await _end(tester);
    });

    testWidgets('Export opens with the selected codes chosen', (
      WidgetTester tester,
    ) async {
      final ProviderContainer container = await _history(tester, seed: _sample);
      await tester.longPress(find.text('pub.dev'));
      await _settle(tester);
      await tester.tap(find.text('Select').last);
      await _settle(tester);
      await tester.tap(find.text('Export'));
      await _settle(tester);
      expect(_path(container), '/history/export');
      expect(find.text('The selected ones'), findsOneWidget);
      expect(find.text('1 code'), findsOneWidget);
      expect(find.text('6 codes'), findsOneWidget);
      await _end(tester);
    });
  });

  group('saved batches', () {
    testWidgets('a batch is one row that opens the batch', (
      WidgetTester tester,
    ) async {
      late FolderRow shelf;
      final ProviderContainer container = await _history(
        tester,
        seed: (HistoryRepository h) async => shelf = await _batch(h),
      );
      expect(find.byType(HistoryRow), findsNWidgets(2));
      expect(find.text('Shelf A'), findsOneWidget);
      expect(find.text('Batch · 2 codes · 3 scans'), findsOneWidget);
      expect(find.byType(BatchThumbnail), findsOneWidget);
      expect(find.text('B-2'), findsNothing);

      await tester.tap(find.text('Shelf A'));
      await _settle(tester);
      final Uri at = container.read(routerProvider).state.uri;
      expect(at.path, batchPath(shelf.id));
      expect(openedFromHistory(at), isTrue);
      await _end(tester);
    });

    testWidgets('a search and a filter find the codes in it', (
      WidgetTester tester,
    ) async {
      final ProviderContainer container = await _history(tester, seed: _batch);
      await tester.enterText(find.byType(EditableText), 'B-2');
      await tester.pump(const Duration(milliseconds: 200));
      await _settle(tester);
      expect(find.byType(HistoryRow), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(HistoryRow),
          matching: find.text('B-2', findRichText: true),
        ),
        findsOneWidget,
      );
      expect(find.text('Shelf A'), findsNothing);

      await tester.tap(find.text('Cancel'));
      await _settle(tester);
      expect(find.text('Shelf A'), findsOneWidget);

      container
          .read(historyQueryProvider.notifier)
          .update((HistoryQuery q) => q.toggleKind('text'));
      await _settle(tester);
      expect(find.text('Shelf A'), findsNothing);
      expect(find.byType(HistoryRow), findsNWidgets(2));
      expect(find.text('A-1'), findsOneWidget);
      expect(find.text('B-2'), findsOneWidget);
      await _end(tester);
    });

    testWidgets('selected and deleted, it goes with its codes; Undo', (
      WidgetTester tester,
    ) async {
      final ProviderContainer container = await _history(tester, seed: _batch);
      await tester.tap(find.text('Select'));
      await _settle(tester);
      await tester.tap(find.text('Shelf A'));
      await tester.pump();
      expect(find.text('1 selected'), findsOneWidget);
      await tester.tap(find.text('Delete'));
      await _settle(tester);
      expect(find.text('Shelf A'), findsNothing);
      final HistoryRepository h = container.read(historyProvider);
      expect(
        (await tester.runAsync(h.list))!.map((CodeRow c) => c.title),
        <String>['pub.dev'],
      );
      expect(await tester.runAsync(() => h.watchFolders().first), isEmpty);

      await tester.tap(find.text('Undo'));
      await _settle(tester);
      expect(find.text('Shelf A'), findsOneWidget);
      expect(await tester.runAsync(h.list), hasLength(4));
      await _end(tester);
    });

    testWidgets('the desktop table shows it as one row', (
      WidgetTester tester,
    ) async {
      await _history(tester, size: desktopSize, seed: _batch);
      expect(find.text('Shelf A · 2 codes'), findsOneWidget);
      expect(find.text('Batch'), findsOneWidget);
      expect(find.text('Code 128'), findsOneWidget);
      expect(find.text('B-2'), findsNothing);
      await _end(tester);
    });
  });

  group('note sheet', () {
    testWidgets('keeps the note, the folder and a new tag', (
      WidgetTester tester,
    ) async {
      final ProviderContainer container = await _history(
        tester,
        seed: (HistoryRepository h) async {
          await h.add(_code('a'));
          await h.addFolder('Work');
        },
      );
      final HistoryRepository h = container.read(historyProvider);
      final String id = (await tester.runAsync(h.list))!.single.id;
      showCodeNoteSheet(tester.element(find.byType(HistoryPage)), id).ignore();
      await _settle(tester);
      expect(find.text('Note, folder and tags'), findsOneWidget);
      expect(find.byType(ZxSwitch), findsNothing, reason: 'Place is off');

      await tester.enterText(
        find
            .descendant(
              of: find.byType(CodeNoteSheet),
              matching: find.byType(EditableText),
            )
            .first,
        'Front desk',
      );
      await tester.tap(find.byType(ZxDropdown<String>));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(CompositedTransformFollower),
          matching: find.text('Work'),
        ),
      );
      await _settle(tester);
      await tester.tap(find.text('Add tag'));
      await tester.pump();
      await tester.enterText(find.byType(EditableText).last, 'office');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await _settle(tester);
      expect(find.text('#office'), findsOneWidget);

      await tester.tap(find.text('Done'));
      await _settle(tester);
      final HistoryEntry entry = (await tester.runAsync(
        () => h.entries(const HistoryFilter()),
      ))!.single;
      expect(entry.note, 'Front desk');
      expect(entry.tags, <String>['office']);
      expect(entry.folderName, 'Work');
      expect(find.text('Front desk'), findsOneWidget, reason: 'in the list');
      await _end(tester);
    });

    testWidgets('shows the place kept, whatever Save the place is now', (
      WidgetTester tester,
    ) async {
      final ProviderContainer container = await _history(
        tester,
        seed: (HistoryRepository h) async {
          final CodeRow a = await h.add(_code('a'));
          await h.edit(
            a.id,
            latitude: const Value<double?>(40.18),
            longitude: const Value<double?>(44.51),
          );
        },
      );
      expect(container.read(privacyProvider).place, isFalse);
      final HistoryRepository h = container.read(historyProvider);
      final String id = (await tester.runAsync(h.list))!.single.id;
      showCodeNoteSheet(tester.element(find.byType(HistoryPage)), id).ignore();
      await _settle(tester);
      expect(find.text('40.18000, 44.51000'), findsOneWidget);
      expect(
        find.text('Saved while Save the place was on in Settings'),
        findsOneWidget,
      );

      await tester.tap(find.byType(ZxSwitch));
      await _settle(tester);
      final CodeRow? code = await tester.runAsync<CodeRow?>(() => h.byId(id));
      expect(code!.latitude, isNull);
      expect(code.longitude, isNull);
      await _end(tester);
    });
  });

  group('folders', () {
    testWidgets('a new folder, then its codes', (WidgetTester tester) async {
      final ProviderContainer container = await _history(
        tester,
        seed: (HistoryRepository h) async {
          final FolderRow work = await h.addFolder('Work');
          final CodeRow a = await h.add(_code('a'));
          await h.add(_code('b'));
          await h.moveToFolder(<String>[a.id], work.id);
        },
      );
      await tester.tap(find.text('Folders'));
      await _settle(tester);
      expect(_path(container), historyFoldersPath);
      expect(find.text('Work'), findsOneWidget);

      await tester.tap(find.text('New folder'));
      await _settle(tester);
      await tester.enterText(find.byType(EditableText), 'Receipts');
      await tester.pump();
      await tester.tap(
        find.descendant(of: find.byType(Dialog), matching: find.text('Create')),
      );
      await _settle(tester);
      expect(find.text('Receipts'), findsOneWidget);

      await tester.tap(find.text('Work'));
      await _settle(tester);
      expect(_path(container), AppSection.history.path);
      expect(find.byType(HistoryRow), findsOneWidget);
      expect(find.text('a'), findsOneWidget);
      await _end(tester);
    });
  });

  group('the desktop table', () {
    testWidgets('Import opens the import of History', (
      WidgetTester tester,
    ) async {
      final ProviderContainer container = await _history(
        tester,
        size: desktopSize,
        seed: _sample,
      );
      await tester.tap(find.text('Import'));
      await _settle(tester);
      final Uri at = container.read(routerProvider).state.uri;
      expect(at.path, '/history/export');
      expect(at.queryParameters['mode'], 'import');
      await _end(tester);
    });

    testWidgets('Cmd-click and Shift-click select, Delete deletes', (
      WidgetTester tester,
    ) async {
      final ProviderContainer container = await _history(
        tester,
        size: desktopSize,
        seed: (HistoryRepository h) async {
          for (final String p in <String>['a', 'b', 'c', 'd']) {
            await h.add(_code(p));
          }
        },
      );
      expect(find.text('CODE'), findsOneWidget);
      expect(find.text('FOLDERS'), findsNothing, reason: 'no folders yet');

      await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
      await tester.tap(find.text('d'));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
      await tester.pump();
      expect(find.text('1 selected'), findsOneWidget);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.tap(find.text('b'));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pump();
      expect(find.text('3 selected'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.delete);
      await _settle(tester);
      expect(find.text('3 codes deleted'), findsOneWidget);
      final List<CodeRow>? left = await tester.runAsync(
        container.read(historyProvider).list,
      );
      expect(left!.single.title, 'a');
      await _end(tester);
    });
  });
}
