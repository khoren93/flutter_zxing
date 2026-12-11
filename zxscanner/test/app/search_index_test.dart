import 'package:flutter_test/flutter_test.dart';
import 'package:zxscanner/app/code_labels.dart';
import 'package:zxscanner/app/search_index.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/platform/system_search.dart';

import '../data/support.dart';
import '../support/fake_system_surfaces.dart';

class _Labels implements CodeLabels {
  const _Labels([this.prefix = '']);

  final String prefix;

  @override
  String kind(String kind) => '$prefix$kind';

  @override
  String format(String format) => format.toUpperCase();
}

/// Lets the database's streams, the index's timer and its calls run.
Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 50));

void main() {
  late AppDatabase db;
  late HistoryRepository history;
  late FakeSystemSearch search;
  late HistorySearchIndex index;

  setUp(() {
    db = testDatabase();
    history = HistoryRepository(db);
    search = FakeSystemSearch();
    index = HistorySearchIndex(
      history: history,
      search: search,
      labels: const _Labels(),
      delay: Duration.zero,
    );
  });

  tearDown(() async {
    index.dispose();
    await db.close();
  });

  Future<CodeRow> scan(String payload, {String kind = 'url', String? title}) =>
      history.add(
        NewCode(
          origin: CodeOrigin.camera,
          format: 'qrCode',
          payload: payload,
          kind: kind,
          title: title ?? '',
        ),
      );

  test('indexes History in place of what was there', () async {
    final CodeRow a = await scan('https://pub.dev', title: 'pub.dev');
    final CodeRow b = await scan('hello', kind: 'text');
    await index.setOn(true);
    await settle();
    expect(search.calls, <String>['replace']);
    expect(search.indexed.keys, unorderedEquals(<String>[a.id, b.id]));
    expect(search.indexed[a.id]!.title, 'pub.dev');
    expect(search.indexed[a.id]!.description, 'url · QRCODE\nhttps://pub.dev');
  });

  test('follows new, changed and deleted codes', () async {
    final CodeRow a = await scan('https://pub.dev');
    await index.setOn(true);
    await settle();
    search.calls.clear();

    final CodeRow b = await scan('https://flutter.dev');
    await settle();
    expect(search.calls, <String>['remove', 'index']);
    expect(search.removed.last, isEmpty);
    expect(search.batches.last.map((SearchEntry e) => e.id), <String>[b.id]);

    await history.edit(a.id, title: 'Package site');
    await settle();
    expect(search.batches.last.map((SearchEntry e) => e.id), <String>[a.id]);
    expect(search.indexed[a.id]!.title, 'Package site');

    await history.delete(<String>[b.id]);
    await settle();
    expect(search.removed.last, <String>[b.id]);
    expect(search.indexed.keys, <String>[a.id]);
  });

  test('a lock empties the index and keeps it empty', () async {
    await scan('https://pub.dev');
    await index.setOn(true);
    await settle();
    expect(search.indexed, hasLength(1));

    await index.setOn(false);
    await scan('https://flutter.dev');
    await settle();
    expect(search.calls.last, 'removeAll');
    expect(search.indexed, isEmpty);

    // Unlocked again: everything goes back in.
    await index.setOn(true);
    await settle();
    expect(search.calls.last, 'replace');
    expect(search.indexed, hasLength(2));
  });

  test('starting locked empties what an earlier run left', () async {
    await index.setOn(false);
    expect(search.calls, <String>['removeAll']);
  });

  test('new labels index everything again', () async {
    final CodeRow a = await scan('hello', kind: 'text');
    await index.setOn(true);
    await settle();
    await index.setLabels(const _Labels('kind:'));
    await settle();
    expect(search.calls.last, 'replace');
    expect(search.indexed[a.id]!.description, startsWith('kind:text'));
  });

  test('a private kind gives its name, never its text', () {
    final CodeRow row = CodeRow(
      id: 'w',
      createdAt: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026),
      origin: CodeOrigin.camera,
      format: 'qrCode',
      payload: 'WIFI:S:Studio 5G;T:WPA;P:secret;;',
      kind: 'wifi',
      title: 'Studio 5G',
      favourite: false,
    );
    final SearchEntry entry = searchEntryOf(
      HistoryEntry(
        code: row,
        repeats: 1,
        favourite: false,
        note: null,
        tags: const <String>['home'],
        folderName: 'Office',
      ),
      const _Labels(),
    );
    expect(entry.title, 'Studio 5G');
    expect(entry.description, 'wifi · QRCODE');
    expect(entry.description, isNot(contains('secret')));
    expect(entry.keywords, <String>['home', 'Office']);
  });
}
