import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/library.dart';
import 'package:zxscanner/features/history/history_state.dart';

import 'support.dart';

void main() {
  late AppDatabase db;
  late HistoryRepository history;

  setUp(() {
    db = testDatabase();
    history = HistoryRepository(db);
  });

  tearDown(() => db.close());

  Future<CodeRow> add(
    String payload, {
    String format = 'qrCode',
    String kind = 'text',
    CodeOrigin origin = CodeOrigin.camera,
    String? note,
  }) => history.add(
    NewCode(
      origin: origin,
      format: format,
      payload: payload,
      kind: kind,
      title: payload,
      note: note,
    ),
  );

  Future<List<String>> titles([
    HistoryFilter filter = const HistoryFilter(),
  ]) async => <String>[
    for (final HistoryEntry e in await history.entries(filter)) e.code.title,
  ];

  group('entries', () {
    test('fold repeats into the newest, newest first', () async {
      await add('a');
      final CodeRow b = await add('b');
      await add('a');
      final CodeRow a3 = await add('a');
      await add('a', format: 'dataMatrix');

      final List<HistoryEntry> entries = await history.entries(
        const HistoryFilter(),
      );
      expect(entries.map((HistoryEntry e) => e.code.title), <String>[
        'a',
        'a',
        'b',
      ]);
      expect(entries[0].code.format, 'dataMatrix');
      expect(entries[0].repeats, 1);
      expect(entries[1].id, a3.id);
      expect(entries[1].repeats, 3);
      expect(entries[2].id, b.id);
      expect(await history.countEntries(const HistoryFilter()), 3);
    });

    test('created codes and codes without a payload stay apart', () async {
      await add('x', origin: CodeOrigin.created);
      await add('x', origin: CodeOrigin.created);
      await add('');
      await add('');
      await add('x');
      expect(await titles(), hasLength(5));
    });

    test('carry the newest note, any favourite, tags and folder', () async {
      final FolderRow folder = await history.addFolder('Work');
      final CodeRow first = await add('a', note: 'desk');
      final CodeRow second = await add('a');
      await history.edit(first.id, favourite: true);
      await history.edit(second.id, folderId: Value<String?>(folder.id));
      final TagRow t1 = await history.tag('office');
      final TagRow t2 = await history.tag('Guest');
      await history.setTags(second.id, <String>{t1.id, t2.id});

      final HistoryEntry entry = (await history.entries(const HistoryFilter()))
          .single;
      expect(entry.id, second.id);
      expect(entry.favourite, isTrue);
      expect(entry.note, 'desk');
      expect(entry.tags, <String>['Guest', 'office']);
      expect(entry.folderName, 'Work');
    });

    test('come in pages', () async {
      for (int i = 0; i < 25; i++) {
        await add('code $i');
      }
      final List<HistoryEntry> page = await history.entries(
        const HistoryFilter(),
        offset: 10,
        limit: 10,
      );
      expect(page.first.code.title, 'code 14');
      expect(page.last.code.title, 'code 5');
      expect(
        await history.entries(const HistoryFilter(), offset: 20, limit: 10),
        hasLength(5),
      );
    });

    test('filter by kind, time and note', () async {
      await add('https://a.example', kind: 'url');
      await add('Studio', kind: 'wifi', note: ' ');
      await add('4006381333931', kind: 'product', note: 'milk');
      expect(
        await titles(const HistoryFilter(kinds: <String>{'url', 'wifi'})),
        <String>['Studio', 'https://a.example'],
      );
      expect(await titles(const HistoryFilter(kinds: <String>{})), isEmpty);
      expect(await titles(const HistoryFilter(withNote: true)), <String>[
        '4006381333931',
      ]);
      // The test clock moves 1 s on every reading: the second code was
      // added at 9:00:02.
      expect(
        await titles(HistoryFilter(since: DateTime.utc(2026, 12, 6, 9, 0, 2))),
        <String>['4006381333931', 'Studio'],
      );
      expect(
        await titles(HistoryFilter(before: DateTime.utc(2026, 12, 6, 9, 0, 3))),
        <String>['Studio', 'https://a.example'],
      );
      expect(
        await titles(
          HistoryFilter(
            since: DateTime.utc(2026, 12, 6, 9, 0, 2),
            before: DateTime.utc(2026, 12, 6, 9, 0, 3),
          ),
        ),
        <String>['Studio'],
      );
    });

    test('search finds entries and counts them by kind', () async {
      await add('lagoon.example', kind: 'url');
      await add('Home', kind: 'wifi', note: 'Lagoon style');
      await add('Studio', kind: 'wifi', note: 'Lagoon office');
      await add('Studio', kind: 'wifi');
      await add('Other', kind: 'wifi');
      const HistoryFilter search = HistoryFilter(query: 'lagoon');
      expect(await history.countEntries(search), 3);
      expect(await history.kindCounts(search), <String, int>{
        'wifi': 2,
        'url': 1,
      });
    });

    test('watchEntryCount follows changes', () async {
      final Stream<int> counts = history.watchEntryCount(const HistoryFilter());
      final List<int> seen = <int>[];
      final Future<void> done = counts.take(3).forEach(seen.add);
      await pumpEventQueue();
      final CodeRow a = await add('a');
      await pumpEventQueue();
      await history.delete(<String>[a.id]);
      await done;
      expect(seen, <int>[0, 1, 0]);
    });
  });

  group('actions on entries', () {
    test('entryIds lists every entry; withRepeats adds the repeats', () async {
      final CodeRow a1 = await add('a');
      final CodeRow b = await add('b');
      final CodeRow a2 = await add('a');
      final CodeRow made = await add('a', origin: CodeOrigin.created);
      expect(await history.entryIds(const HistoryFilter()), <String>[
        made.id,
        a2.id,
        b.id,
      ]);
      expect((await history.withRepeats(<String>[a2.id])).toSet(), <String>{
        a1.id,
        a2.id,
      });
      expect(await history.withRepeats(<String>[made.id]), <String>[made.id]);
    });

    test('favourite, move and tag several at once', () async {
      final CodeRow a = await add('a');
      final CodeRow b = await add('b');
      final FolderRow folder = await history.addFolder('Trip');
      final TagRow tag = await history.tag('todo');
      final TagRow other = await history.tag('keep');
      await history.setTags(a.id, <String>{other.id});

      await history.setFavourite(<String>[a.id, b.id], true);
      await history.moveToFolder(<String>[a.id, b.id], folder.id);
      await history.addTag(<String>[a.id, b.id], tag.id);

      for (final CodeRow code in <CodeRow>[a, b]) {
        final CodeRow now = (await history.byId(code.id))!;
        expect(now.favourite, isTrue);
        expect(now.folderId, folder.id);
      }
      expect((await history.tagsOf(a.id)).map((TagRow t) => t.name), <String>[
        'keep',
        'todo',
      ]);
      expect((await history.tagsOf(b.id)).single.name, 'todo');

      await history.moveToFolder(<String>[a.id], null);
      expect((await history.byId(a.id))!.folderId, isNull);
    });

    test('deleting with repeats and undoing brings all back', () async {
      await add('a');
      final CodeRow a2 = await add('a');
      final List<String> ids = await history.withRepeats(<String>[a2.id]);
      await history.delete(ids);
      expect(await history.countEntries(const HistoryFilter()), 0);
      await history.restore(ids);
      final HistoryEntry entry = (await history.entries(const HistoryFilter()))
          .single;
      expect(entry.repeats, 2);
    });

    test('undo brings back the My code deleted with its code only', () async {
      final LibraryRepository library = LibraryRepository(db);
      final CodeRow a = await add('wifi');
      final CodeRow b = await add('card');
      await library.addMyCode(a.id);
      await library.addMyCode(b.id);
      final MyCodeRow removedBefore = (await db.select(db.myCodes).get())
          .firstWhere((MyCodeRow m) => m.codeId == b.id);
      await library.removeMyCode(removedBefore.id);

      await history.delete(<String>[a.id, b.id]);
      await history.restore(<String>[a.id, b.id]);
      final List<MyCodeRow> live = await (db.select(
        db.myCodes,
      )..where(($MyCodesTable m) => m.deletedAt.isNull())).get();
      expect(live.map((MyCodeRow m) => m.codeId), <String>[a.id]);
    });

    test('the place can be cleared', () async {
      final CodeRow code = await history.add(
        const NewCode(
          origin: CodeOrigin.camera,
          format: 'qrCode',
          payload: 'here',
          latitude: 40.18,
          longitude: 44.51,
        ),
      );
      await history.edit(
        code.id,
        latitude: const Value<double?>(null),
        longitude: const Value<double?>(null),
      );
      final CodeRow now = (await history.byId(code.id))!;
      expect(now.latitude, isNull);
      expect(now.longitude, isNull);
    });
  });

  group('saved batches', () {
    /// A batch "Shelf A": A-1 twice and B-2 as EAN-13 and Code 128, saved
    /// between "before" and "after", with A-1 also outside it.
    Future<FolderRow> seed() async {
      await add('before');
      await add('A-1');
      final FolderRow shelf = await history.addFolder('Shelf A', batch: true);
      await history.addAll(<NewCode>[
        for (final (String text, String format) in <(String, String)>[
          ('A-1', 'ean13'),
          ('B-2', 'code128'),
          ('A-1', 'ean13'),
        ])
          NewCode(
            origin: CodeOrigin.camera,
            format: format,
            payload: text,
            title: text,
            folderId: shelf.id,
          ),
      ]);
      await add('after');
      return shelf;
    }

    const HistoryFilter list = HistoryFilter(batches: true);

    test('are one entry, at the time of their newest code', () async {
      final FolderRow shelf = await seed();
      final List<HistoryEntry> entries = await history.entries(list);
      expect(
        <String>[
          for (final HistoryEntry e in entries) e.batch?.name ?? e.code.title,
        ],
        <String>['after', 'Shelf A', 'A-1', 'before'],
      );
      final HistoryEntry batch = entries[1];
      expect(batch.id, batchEntryId(shelf.id));
      expect(batchOfEntryId(batch.id), shelf.id);
      expect(batch.batch!.codes, 2);
      expect(batch.batch!.scans, 3);
      expect(batch.batch!.formats, 2);
      expect(batch.code.folderId, shelf.id);
      // A-1 outside the batch is not folded with the scans in it.
      expect(entries[2].repeats, 1);
      expect(await history.countEntries(list), 4);
      expect(await history.entryIds(list), <String>[
        for (final HistoryEntry e in entries) e.id,
      ]);
    });

    test('without the list, their codes are entries of their own', () async {
      await seed();
      // A-1 of the batch folded twice, then B-2, then A-1 as a QR code.
      expect(await titles(), <String>['after', 'A-1', 'B-2', 'A-1', 'before']);
      expect(
        (await history.entries(const HistoryFilter()))
            .where((HistoryEntry e) => e.batch != null),
        isEmpty,
      );
    });

    test('a search finds the codes in them one by one', () async {
      await seed();
      // History lists batches as one only while nothing narrows it.
      final DateTime now = DateTime(2026, 12, 12);
      expect(const HistoryQuery().filter(now).batches, isTrue);
      expect(const HistoryQuery(text: 'B-2').filter(now).batches, isFalse);
      expect(
        const HistoryQuery(favouritesOnly: true).filter(now).batches,
        isFalse,
      );
      expect(
        await titles(const HistoryQuery(text: 'B-2').filter(now)),
        <String>['B-2'],
      );
      expect(
        await titles(const HistoryFilter(kinds: <String>{'text'})),
        <String>['after', 'A-1', 'B-2', 'A-1', 'before'],
      );
    });

    test('an ordinary folder is no batch', () async {
      final FolderRow work = await history.addFolder('Work');
      await history.add(
        NewCode(
          origin: CodeOrigin.camera,
          format: 'qrCode',
          payload: 'w',
          title: 'w',
          folderId: work.id,
        ),
      );
      final HistoryEntry only = (await history.entries(list)).single;
      expect(only.batch, isNull);
      expect(only.folderName, 'Work');
    });

    test('acting on the entry acts on its codes only', () async {
      final FolderRow shelf = await seed();
      final List<String> ids = await history.withRepeats(<String>[
        batchEntryId(shelf.id),
      ]);
      expect(ids, unorderedEquals(await history.codesOf(shelf.id)));
      expect(ids, hasLength(3));
    });

    test('a deleted batch shows its codes no more', () async {
      final FolderRow shelf = await seed();
      final List<String> gone = await history.deleteBatch(shelf.id);
      expect(await titles(list), <String>['after', 'A-1', 'before']);
      await history.restoreBatch(shelf.id, gone);
      expect(await history.countEntries(list), 4);
    });
  });

  group('counts', () {
    test('folders and tags count their live codes', () async {
      final FolderRow work = await history.addFolder('Work');
      final FolderRow home = await history.addFolder('Home');
      final CodeRow a = await add('a');
      final CodeRow b = await add('b');
      await history.moveToFolder(<String>[a.id, b.id], work.id);
      final TagRow tag = await history.tag('office');
      await history.addTag(<String>[a.id, b.id], tag.id);
      await history.delete(<String>[b.id]);

      final List<FolderCount> folders = await history.watchFolderCounts().first;
      expect(
        folders.map((FolderCount f) => (f.folder.id, f.codes)),
        <(String, int)>[(work.id, 1), (home.id, 0)],
      );
      final List<TagCount> tags = await history.watchTagCounts().first;
      expect(tags.single.codes, 1);
    });
  });

  test('10 000 codes: a page is read without the rest', () async {
    await db.batch((Batch batch) {
      final DateTime start = DateTime.utc(2026);
      batch.insertAll(db.codes, <CodesCompanion>[
        for (int i = 0; i < 10000; i++)
          CodesCompanion.insert(
            id: 'c$i',
            createdAt: start.add(Duration(minutes: i)),
            updatedAt: start.add(Duration(minutes: i)),
            origin: CodeOrigin.camera,
            format: 'qrCode',
            payload: Value<String>('payload $i'),
            title: Value<String>('Code $i'),
          ),
      ]);
    });
    final Stopwatch watch = Stopwatch()..start();
    expect(await history.countEntries(const HistoryFilter()), 10000);
    final List<HistoryEntry> page = await history.entries(
      const HistoryFilter(),
      offset: 9950,
    );
    watch.stop();
    expect(page, hasLength(50));
    expect(page.last.code.title, 'Code 0');
    // Generous: the point is that a page does not read every row into Dart.
    expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
  });
}
