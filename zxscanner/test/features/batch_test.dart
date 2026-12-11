import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/router.dart';
import 'package:zxscanner/app/routes.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/providers.dart';
import 'package:zxscanner/features/result/batch_page.dart';

import '../support/app.dart';
import '../support/fake_code_files.dart';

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

/// A batch "Shelf A" of A-1 (twice) and B-2, and C-3 outside it; the
/// folder's id.
Future<String> _batch(WidgetTester tester, ProviderContainer c) async =>
    (await tester.runAsync(() async {
      final HistoryRepository h = c.read(historyProvider);
      final FolderRow folder = await h.addFolder('Shelf A', batch: true);
      for (final String text in <String>['A-1', 'B-2', 'A-1', 'C-3']) {
        await h.add(
          NewCode(
            origin: CodeOrigin.camera,
            format: 'code128',
            payload: text,
            title: text,
            folderId: text == 'C-3' ? null : folder.id,
          ),
        );
      }
      return folder.id;
    }))!;

Future<T> _db<T>(WidgetTester tester, Future<T> Function() work) async =>
    (await tester.runAsync(work)) as T;

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await _settle(tester);
}

void main() {
  testWidgets('Export takes the codes of the batch only', (
    WidgetTester tester,
  ) async {
    final FakeCodeFiles files = FakeCodeFiles();
    final ProviderContainer c = await pumpApp(tester, files: files);
    final String id = await _batch(tester, c);
    unawaited(c.read(routerProvider).push(batchPath(id)));
    await _settle(tester);

    await _tap(tester, find.text('Export'));
    expect(c.read(routerProvider).state.uri.path, '/history/export');
    expect(find.text('This batch'), findsOneWidget);
    expect(find.text('Shelf A · 3 codes'), findsOneWidget);

    await _tap(tester, find.text('JSON'));
    await _tap(tester, find.text('Export 3 codes'));
    final Map<String, Object?> json =
        jsonDecode(utf8.decode(files.last!)) as Map<String, Object?>;
    expect(<Object?>[
      for (final Object? code in json['codes']! as List<Object?>)
        (code! as Map<String, Object?>)['text'],
    ], unorderedEquals(<String>['A-1', 'A-1', 'B-2']));
    await _end(tester);
  });

  testWidgets('Rename names the batch anew', (WidgetTester tester) async {
    final ProviderContainer c = await pumpApp(tester);
    final String id = await _batch(tester, c);
    unawaited(c.read(routerProvider).push(batchPath(id)));
    await _settle(tester);

    await _tap(tester, find.text('Rename'));
    await tester.enterText(find.byType(EditableText), 'Shelf B');
    await _tap(tester, find.text('Save'));
    expect(find.text('Shelf B'), findsOneWidget);
    final List<FolderRow> folders = await _db(
      tester,
      () => c.read(historyProvider).watchFolders().first,
    );
    expect(folders.single.name, 'Shelf B');
    await _end(tester);
  });

  testWidgets('More deletes the batch, goes back and offers Undo', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    final String id = await _batch(tester, c);
    unawaited(c.read(routerProvider).push(batchPath(id)));
    await _settle(tester);

    await _tap(tester, find.bySemanticsLabel('More'));
    await _tap(tester, find.text('Delete'));
    expect(find.byType(BatchPage), findsNothing);
    expect(find.text('Shelf A deleted'), findsOneWidget);
    final HistoryRepository h = c.read(historyProvider);
    expect(
      await _db(tester, () => h.list(HistoryFilter(folderId: id))),
      isEmpty,
    );
    expect(await _db(tester, () => h.watchFolders().first), isEmpty);
    // The code outside the batch stays.
    expect(await _db(tester, () => h.list()), hasLength(1));

    await _tap(tester, find.text('Undo'));
    expect(
      await _db(tester, () => h.list(HistoryFilter(folderId: id))),
      hasLength(3),
    );
    expect(
      (await _db(tester, () => h.watchFolders().first)).single.name,
      'Shelf A',
    );
    await _end(tester);
  });

  testWidgets('the folder of a code opens its batch', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    final String id = await _batch(tester, c);
    final CodeRow b2 = (await _db(
      tester,
      () => c.read(historyProvider).list(HistoryFilter(folderId: id)),
    )).firstWhere((CodeRow r) => r.payload == 'B-2');
    unawaited(c.read(routerProvider).push(resultPath(b2.id)));
    await _settle(tester);

    await tester.scrollUntilVisible(
      find.text('Shelf A'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await _tap(tester, find.text('Shelf A'));
    expect(c.read(routerProvider).state.uri.path, batchPath(id));
    expect(find.byType(BatchPage), findsOneWidget);
    await _end(tester);
  });

  testWidgets('a folder opens as a batch from its menu', (
    WidgetTester tester,
  ) async {
    final ProviderContainer c = await pumpApp(tester);
    final String id = await _batch(tester, c);
    c.read(routerProvider).go(historyFoldersPath);
    await _settle(tester);

    await tester.longPress(find.text('Shelf A'));
    await _settle(tester);
    await _tap(tester, find.text('Open as a batch'));
    expect(c.read(routerProvider).state.uri.path, batchPath(id));
    expect(find.text('Shelf A'), findsOneWidget);
    expect(find.text('2 codes · 3 scans'), findsOneWidget);
    expect(find.text('BATCH'), findsOneWidget);
    await _end(tester);
  });

  testWidgets('an ordinary folder is no batch', (WidgetTester tester) async {
    final ProviderContainer c = await pumpApp(tester);
    final String id = (await tester.runAsync(() async {
      final HistoryRepository h = c.read(historyProvider);
      final FolderRow folder = await h.addFolder('Work');
      await h.add(
        NewCode(
          origin: CodeOrigin.camera,
          format: 'code128',
          payload: 'W-1',
          folderId: folder.id,
        ),
      );
      return folder.id;
    }))!;
    c.read(routerProvider).go(historyFoldersPath);
    await _settle(tester);

    await tester.longPress(find.text('Work'));
    await _settle(tester);
    expect(find.text('Open as a batch'), findsNothing);
    expect(find.text('Rename'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await _settle(tester);

    // From a code's Folder row it still lists its codes, without BATCH.
    unawaited(c.read(routerProvider).push(batchPath(id)));
    await _settle(tester);
    expect(find.byType(BatchPage), findsOneWidget);
    expect(find.text('1 code · 1 scan'), findsOneWidget);
    expect(find.text('BATCH'), findsNothing);
    await _end(tester);
  });
}
