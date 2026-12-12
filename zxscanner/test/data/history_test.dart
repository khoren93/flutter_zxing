import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';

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
    String title = '',
    String format = 'qrCode',
    CodeOrigin origin = CodeOrigin.camera,
    String? note,
  }) => history.add(
    NewCode(
      origin: origin,
      format: format,
      payload: payload,
      title: title,
      note: note,
    ),
  );

  Future<List<String>> find(String query) async => <String>[
    for (final CodeRow c in await history.list(HistoryFilter(query: query)))
      c.payload,
  ];

  group('codes', () {
    test('a new code gets an id, both times and no deletion mark', () async {
      final CodeRow code = await history.add(
        NewCode(
          origin: CodeOrigin.created,
          format: 'dataMatrix',
          payload: 'hello',
          bytes: Uint8List.fromList(<int>[1, 2, 3]),
          title: 'Hello',
          latitude: 40.18,
          longitude: 44.51,
          design: '{"dots":"round"}',
        ),
      );
      expect(code.id, 'id-1');
      expect(code.createdAt, DateTime.utc(2026, 12, 6, 9, 0, 1));
      expect(code.updatedAt, code.createdAt);
      expect(code.deletedAt, isNull);
      expect(code.origin, CodeOrigin.created);
      expect(code.bytes, <int>[1, 2, 3]);
      expect(code.favourite, isFalse);
      expect(code.design, '{"dots":"round"}');
      expect(await history.byId(code.id), code);
    });

    test('edit changes the fields given and updatedAt only', () async {
      final CodeRow code = await add('https://example.com', title: 'example');
      await history.edit(
        code.id,
        favourite: true,
        note: const Value<String?>('desk'),
      );
      final CodeRow edited = (await history.byId(code.id))!;
      expect(edited.favourite, isTrue);
      expect(edited.note, 'desk');
      expect(edited.title, 'example');
      expect(edited.createdAt, code.createdAt);
      expect(edited.updatedAt.isAfter(code.updatedAt), isTrue);

      await history.edit(code.id, note: const Value<String?>(null));
      expect((await history.byId(code.id))!.note, isNull);
    });

    test('replace puts a made code in place of the old one', () async {
      final CodeRow code = await history.add(
        const NewCode(
          origin: CodeOrigin.created,
          format: 'qrCode',
          payload: 'WIFI:S:Old;;',
          kind: 'wifi',
          title: 'Old',
          design: '{"v":1}',
        ),
      );
      await history.edit(code.id, note: const Value<String?>('desk'));
      final CodeRow? replaced = await history.replace(
        code.id,
        const NewCode(
          origin: CodeOrigin.created,
          format: 'microQrCode',
          payload: 'WIFI:S:New;;',
          kind: 'wifi',
          title: 'New',
          design: '{"v":2}',
        ),
      );
      expect(replaced!.id, code.id);
      expect(replaced.payload, 'WIFI:S:New;;');
      expect(replaced.format, 'microQrCode');
      expect(replaced.title, 'New');
      expect(replaced.design, '{"v":2}');
      expect(replaced.note, 'desk', reason: 'the note stays');
      expect(replaced.createdAt, code.createdAt);
      expect(replaced.updatedAt.isAfter(code.updatedAt), isTrue);
      expect((await history.list()).length, 1);
      expect(await find('New'), <String>['WIFI:S:New;;']);

      await history.delete(<String>[code.id]);
      expect(
        await history.replace(
          code.id,
          const NewCode(
            origin: CodeOrigin.created,
            format: 'qrCode',
            payload: 'x',
          ),
        ),
        isNull,
      );
    });

    test('delete marks the row and hides it; restore brings it back', () async {
      final CodeRow a = await add('a');
      final CodeRow b = await add('b');
      await history.delete(<String>[a.id]);

      expect(await history.byId(a.id), isNull);
      expect((await history.list()).map((CodeRow c) => c.id), <String>[b.id]);
      final CodeRow kept = await (db.select(
        db.codes,
      )..where(($CodesTable c) => c.id.equals(a.id))).getSingle();
      expect(kept.deletedAt, isNotNull);
      expect(kept.updatedAt, kept.deletedAt);

      await history.restore(<String>[a.id]);
      expect(await history.byId(a.id), isNotNull);
      expect((await history.byId(a.id))!.deletedAt, isNull);
    });

    test('a deleted code cannot be edited', () async {
      final CodeRow a = await add('a', title: 'old');
      await history.delete(<String>[a.id]);
      await history.edit(a.id, title: 'new');
      await history.restore(<String>[a.id]);
      expect((await history.byId(a.id))!.title, 'old');
    });

    test('list is newest first', () async {
      await add('first');
      await add('second');
      await add('third');
      expect(await find(''), <String>['third', 'second', 'first']);
    });

    test(
      'findSame returns the newest live code with the same content',
      () async {
        await add('4006381333931', format: 'ean13');
        final CodeRow newer = await add('4006381333931', format: 'ean13');
        await add('4006381333931', format: 'code128');
        expect(
          (await history.findSame('ean13', '4006381333931'))!.id,
          newer.id,
        );
        await history.delete(<String>[newer.id]);
        expect(
          (await history.findSame('ean13', '4006381333931'))!.id,
          isNot(newer.id),
        );
        expect(await history.findSame('ean13', 'nothing'), isNull);
      },
    );

    test('watch follows changes', () async {
      final Stream<List<CodeRow>> stream = history.watch();
      final Future<void> expectation = expectLater(
        stream.map(
          (List<CodeRow> l) => l.map((CodeRow c) => c.payload).toList(),
        ),
        emitsInOrder(<Object>[
          <String>[],
          <String>['a'],
          <String>['b', 'a'],
          <String>['b'],
        ]),
      );
      await pumpEventQueue();
      final CodeRow a = await add('a');
      await pumpEventQueue();
      await add('b');
      await pumpEventQueue();
      await history.delete(<String>[a.id]);
      await expectation;
    });

    test(
      'watchNewest keeps to the newest few the filter lets through',
      () async {
        await add('a', origin: CodeOrigin.created);
        await add('b');
        await add('c', origin: CodeOrigin.created);
        await add('d', origin: CodeOrigin.created);
        final List<CodeRow> newest = await history
            .watchNewest(
              const HistoryFilter(origins: <CodeOrigin>{CodeOrigin.created}),
              2,
            )
            .first;
        expect(newest.map((CodeRow c) => c.payload), <String>['d', 'c']);
      },
    );
  });

  group('search', () {
    setUp(() async {
      await add('https://shop.example.com/item/42', title: 'shop.example.com');
      await add('5901234123457', title: 'Ramen bowl', format: 'ean13');
      await add(
        'WIFI:T:WPA;S:Кофейня Ереван;P:secret;;',
        title: 'Кофейня Ереван',
      );
      await add('Crème brûlée recipe', note: 'Café on the corner');
      await add('東京タワー チケット');
      await add('Ա 100% օգտակար', title: 'Հաշիվ');
    });

    test('finds any part of a word in the title, payload and note', () async {
      expect(await find('example'), <String>[
        'https://shop.example.com/item/42',
      ]);
      expect(await find('1234'), <String>['5901234123457']);
      expect(await find('ramen'), <String>['5901234123457']);
      expect(await find('corner'), <String>['Crème brûlée recipe']);
    });

    test('ignores case and accents', () async {
      expect(await find('RAMEN'), <String>['5901234123457']);
      expect(await find('creme brulee'), <String>['Crème brûlée recipe']);
      expect(await find('cafe'), <String>['Crème brûlée recipe']);
    });

    test('finds Cyrillic, Armenian and CJK text, any case', () async {
      expect(await find('кофейня'), <String>[
        'WIFI:T:WPA;S:Кофейня Ереван;P:secret;;',
      ]);
      expect(await find('ЕРЕВАН'), <String>[
        'WIFI:T:WPA;S:Кофейня Ереван;P:secret;;',
      ]);
      expect(await find('հաշ'), <String>['Ա 100% օգտակար']);
      expect(await find('タワー'), <String>['東京タワー チケット']);
    });

    test('every word must match', () async {
      expect(await find('shop item'), <String>[
        'https://shop.example.com/item/42',
      ]);
      expect(await find('shop ramen'), isEmpty);
    });

    test('words shorter than 3 characters still match', () async {
      expect(await find('42'), <String>['https://shop.example.com/item/42']);
      expect(await find('東京'), <String>['東京タワー チケット']);
      expect(await find('ЕР'), <String>[
        'WIFI:T:WPA;S:Кофейня Ереван;P:secret;;',
      ]);
      expect(await find('хա'), isEmpty);
      expect(await find('Ա'), <String>['Ա 100% օգտակար']);
      expect(await find('%'), <String>['Ա 100% օգտակար']);
      expect(await find('*'), isEmpty);
      expect(await find('?'), isEmpty);
      expect(await find('['), isEmpty);
    });

    test('quotes and operators are plain text', () async {
      expect(await find('"shop'), isEmpty);
      expect(await find('OR'), <String>['Crème brûlée recipe']);
      expect(await find('shop* NOT'), isEmpty);
      expect(await find(r'a\b'), isEmpty);
      expect(await find('[a]'), isEmpty);
    });

    test('follows edits and deletions', () async {
      final CodeRow code = (await history.list(
        const HistoryFilter(query: 'ramen'),
      )).single;
      await history.edit(code.id, title: 'Udon bowl');
      expect(await find('ramen'), isEmpty);
      expect(await find('udon'), <String>['5901234123457']);
      await history.delete(<String>[code.id]);
      expect(await find('udon'), isEmpty);
      await history.restore(<String>[code.id]);
      expect(await find('udon'), <String>['5901234123457']);
    });

    test('finds codes by their tags, and follows tag changes', () async {
      final CodeRow code = (await history.list(
        const HistoryFilter(query: 'ramen'),
      )).single;
      final TagRow tag = await history.tag('Groceries');
      await history.setTags(code.id, <String>{tag.id});
      expect(await find('grocer'), <String>['5901234123457']);

      await history.renameTag(tag.id, 'Pantry');
      expect(await find('grocer'), isEmpty);
      expect(await find('pantry'), <String>['5901234123457']);

      await history.setTags(code.id, <String>{});
      expect(await find('pantry'), isEmpty);

      await history.setTags(code.id, <String>{tag.id});
      await history.deleteTag(tag.id);
      expect(await find('pantry'), isEmpty);
    });

    test('rebuildSearch writes the same index again', () async {
      await db.customStatement('DELETE FROM codes_search');
      expect(await find('ramen'), isEmpty);
      await history.rebuildSearch();
      expect(await find('ramen'), <String>['5901234123457']);
      expect(await find('кофейня'), hasLength(1));
    });
  });

  group('filters', () {
    test('by folder, tag, favourites and origin', () async {
      final FolderRow folder = await history.addFolder('Check-in');
      final CodeRow a = await add('a');
      final CodeRow b = await add('b', origin: CodeOrigin.created);
      final CodeRow c = await add('c', origin: CodeOrigin.image);
      await history.edit(a.id, folderId: Value<String?>(folder.id));
      await history.edit(b.id, favourite: true);
      final TagRow tag = await history.tag('work');
      await history.setTags(c.id, <String>{tag.id});

      Future<List<String>> ids(HistoryFilter f) async => <String>[
        for (final CodeRow r in await history.list(f)) r.payload,
      ];
      expect(await ids(HistoryFilter(folderId: folder.id)), <String>['a']);
      expect(await ids(const HistoryFilter(favouritesOnly: true)), <String>[
        'b',
      ]);
      expect(await ids(HistoryFilter(tagId: tag.id)), <String>['c']);
      expect(
        await ids(
          const HistoryFilter(origins: <CodeOrigin>{CodeOrigin.created}),
        ),
        <String>['b'],
      );
      expect(
        await ids(
          const HistoryFilter(
            origins: <CodeOrigin>{CodeOrigin.camera, CodeOrigin.image},
          ),
        ),
        <String>['c', 'a'],
      );
      expect(await ids(const HistoryFilter(origins: <CodeOrigin>{})), isEmpty);
      expect(
        await ids(HistoryFilter(tagId: tag.id, favouritesOnly: true)),
        isEmpty,
      );
    });
  });

  group('folders', () {
    test('are listed in order and can be renamed and reordered', () async {
      final FolderRow a = await history.addFolder('A');
      final FolderRow b = await history.addFolder('B');
      expect(a.position, 0);
      expect(b.position, 1);
      await history.renameFolder(a.id, 'Alpha');
      await history.reorderFolders(<String>[b.id, a.id]);
      expect(
        (await history.watchFolders().first).map((FolderRow f) => f.name),
        <String>['B', 'Alpha'],
      );
    });

    test('deleting one keeps its codes, out of any folder', () async {
      final FolderRow folder = await history.addFolder('Trip');
      final CodeRow code = await add('ticket');
      await history.edit(code.id, folderId: Value<String?>(folder.id));
      await history.deleteFolder(folder.id);
      expect(await history.watchFolders().first, isEmpty);
      final CodeRow kept = (await history.byId(code.id))!;
      expect(kept.folderId, isNull);
      expect(kept.updatedAt.isAfter(code.updatedAt), isTrue);
    });
  });

  group('tags', () {
    test('one tag per name, ignoring case and spaces', () async {
      final TagRow a = await history.tag('Work');
      final TagRow b = await history.tag('  work ');
      expect(b.id, a.id);
      expect(
        (await history.watchTags().first).map((TagRow t) => t.name),
        <String>['Work'],
      );
    });

    test('a deleted name can be used again', () async {
      final TagRow a = await history.tag('Old');
      await history.deleteTag(a.id);
      final TagRow b = await history.tag('old');
      expect(b.id, isNot(a.id));
    });

    test('setTags marks removed links deleted and revives them', () async {
      final CodeRow code = await add('x');
      final TagRow a = await history.tag('a');
      final TagRow b = await history.tag('b');
      await history.setTags(code.id, <String>{a.id, b.id});
      expect(
        (await history.tagsOf(code.id)).map((TagRow t) => t.name),
        <String>['a', 'b'],
      );

      await history.setTags(code.id, <String>{b.id});
      expect(
        (await history.tagsOf(code.id)).map((TagRow t) => t.name),
        <String>['b'],
      );
      final List<CodeTagRow> links = await db.select(db.codeTags).get();
      expect(links, hasLength(2));
      expect(
        links.singleWhere((CodeTagRow l) => l.tagId == a.id).deletedAt,
        isNotNull,
      );

      await history.setTags(code.id, <String>{a.id, b.id});
      expect(await db.select(db.codeTags).get(), hasLength(2));
      expect(await history.tagsOf(code.id), hasLength(2));
      expect(
        (await history.byId(code.id))!.updatedAt.isAfter(code.updatedAt),
        isTrue,
      );
    });
  });
}
