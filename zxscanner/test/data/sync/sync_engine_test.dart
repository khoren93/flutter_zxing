import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/library.dart';
import 'package:zxscanner/data/sync/sync_engine.dart';
import 'package:zxscanner/data/sync/sync_format.dart';

import '../../support/memory_sync_store.dart';

/// The time all simulated devices share; each reading moves it 1 s.
class _Clock {
  DateTime time = DateTime.utc(2026, 12, 11, 9);

  DateTime read(Duration skew) {
    time = time.add(const Duration(seconds: 1));
    return time.add(skew);
  }
}

/// One simulated device: its own database, ids and journal.
class _Device {
  _Device(
    this.name,
    _Clock clock, {
    Duration skew = Duration.zero,
    int compactAfter = 16,
    bool keepPictures = true,
  }) : db = AppDatabase(
         NativeDatabase.memory(),
         clock: () => clock.read(skew),
         newId: () => '$name-${++_ids}',
       ) {
    engine = SyncEngine(
      db,
      device: 'device-$name',
      platform: 'android',
      compactAfter: compactAfter,
      keepPictures: keepPictures,
    );
  }

  final String name;
  final AppDatabase db;
  late final SyncEngine engine;
  late final HistoryRepository history = HistoryRepository(db);
  late final LibraryRepository library = LibraryRepository(db);
  SyncJournal journal = const SyncJournal();
  static int _ids = 0;

  Future<SyncOutcome> sync(MemorySyncStore store) async {
    final SyncOutcome outcome = await engine.run(store, journal);
    journal = outcome.journal;
    return outcome;
  }

  Future<CodeRow> add(
    String payload, {
    String? folderId,
    Uint8List? picture,
    String? details,
  }) => history.add(
    NewCode(
      origin: CodeOrigin.camera,
      format: 'qrCode',
      payload: payload,
      title: payload,
      folderId: folderId,
      picture: picture,
      details: details,
    ),
  );

  Future<CodeRow> code(String id) => (db.select(
    db.codes,
  )..where(($CodesTable c) => c.id.equals(id))).getSingle();

  /// Every synced row, by table and key, to compare devices.
  Future<Map<String, Object?>> dump() async {
    Future<List<Object?>> rows<T extends Table, R>(
      TableInfo<T, R> table,
    ) async => <Object?>[
      for (final R row in await db.select(table).get())
        (row! as DataClass).toJsonString(),
    ]..sort((Object? a, Object? b) => (a! as String).compareTo(b! as String));
    return <String, Object?>{
      'codes': await rows(db.codes),
      'folders': await rows(db.folders),
      'tags': await rows(db.tags),
      'codeTags': await rows(db.codeTags),
      'stylePresets': await rows(db.stylePresets),
      'myCodes': await rows(db.myCodes),
      'checkIns': await rows(db.checkIns),
    };
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late _Clock clock;
  late MemorySyncStore store;
  late _Device a;
  late _Device b;

  setUp(() {
    clock = _Clock();
    store = MemorySyncStore();
    a = _Device('a', clock);
    b = _Device('b', clock);
  });

  tearDown(() async {
    await a.db.close();
    await b.db.close();
  });

  /// Syncs both devices until neither has anything new.
  Future<void> converge([List<_Device>? devices]) async {
    for (int round = 0; round < 3; round++) {
      for (final _Device d in devices ?? <_Device>[a, b]) {
        await d.sync(store);
      }
    }
  }

  test(
    'a device gets the codes, folders, tags and the rest of another',
    () async {
      final FolderRow folder = await a.history.addFolder('Work');
      final CodeRow code = await a.add(
        'https://example.com',
        folderId: folder.id,
      );
      final TagRow tag = await a.history.tag('urgent');
      await a.history.setTags(code.id, <String>{tag.id});
      await a.history.edit(code.id, note: const Value<String?>('call back'));
      await a.library.addPreset('Mint', '{"fg":"#2ee6b5"}');
      await a.library.addMyCode(code.id);
      final CodeRow binary = await a.history.add(
        NewCode(
          origin: CodeOrigin.image,
          format: 'dataMatrix',
          bytes: Uint8List.fromList(<int>[0, 1, 2, 250, 255]),
          latitude: 40.18,
          longitude: 44.51,
        ),
      );

      final SyncOutcome first = await a.sync(store);
      expect(first.sent, greaterThan(0));
      expect(store.files.keys.single, contains('.full.android.json'));
      final SyncOutcome got = await b.sync(store);
      expect(got.received, first.sent);
      expect(got.codes, 2);

      expect(await b.dump(), await a.dump());
      expect((await b.code(binary.id)).bytes, <int>[0, 1, 2, 250, 255]);
      expect((await b.code(binary.id)).latitude, 40.18);
      // Search knows the code and its tag on the other device too.
      expect(
        (await b.history.list(const HistoryFilter(query: 'urgent'))).single.id,
        code.id,
      );
      expect(got.peers.map((SyncPeer p) => p.id), <String>[
        'device-b',
        'device-a',
      ]);
    },
  );

  test('what came from another device is not sent back', () async {
    await b.sync(store);
    await a.add('one');
    await a.sync(store);
    final int writes = store.writes;
    final SyncOutcome got = await b.sync(store);
    expect(got.received, 1);
    expect(got.sent, 0);
    expect(store.writes, writes);
  });

  test('an edit that took its time over a sync still goes out', () async {
    final CodeRow code = await a.add('slow');
    await a.sync(store);
    // Its time was read a moment before the sync, its row written after.
    clock.time = clock.time.subtract(const Duration(seconds: 2));
    await a.history.edit(code.id, title: 'late');
    expect((await a.sync(store)).sent, 1);
    // Sent once only.
    expect((await a.sync(store)).sent, 0);
  });

  test('the later edit of a row wins on both devices', () async {
    final CodeRow code = await a.add('shared');
    await converge();

    await a.history.edit(code.id, note: const Value<String?>('from a'));
    await b.history.edit(code.id, title: 'from b');
    await converge();

    final CodeRow onA = await a.code(code.id);
    expect(onA.title, 'from b');
    // Last writer wins per row: B's row carried no note.
    expect(onA.note, isNull);
    expect(await a.dump(), await b.dump());
  });

  test('a delete beats an older edit on the other device', () async {
    final CodeRow code = await a.add('to delete');
    await converge();

    await b.history.edit(code.id, title: 'edited first');
    await a.history.delete(<String>[code.id]);
    await converge();

    expect((await a.code(code.id)).deletedAt, isNotNull);
    expect((await b.code(code.id)).deletedAt, isNotNull);
    expect(await b.history.byId(code.id), isNull);
    expect(await a.dump(), await b.dump());
  });

  test('an edit made after a delete brings the row back', () async {
    final CodeRow code = await a.add('back again');
    await converge();

    await a.history.delete(<String>[code.id]);
    await b.history.edit(code.id, title: 'edited later');
    await converge();

    expect((await a.code(code.id)).deletedAt, isNull);
    expect((await a.code(code.id)).title, 'edited later');
    expect(await a.dump(), await b.dump());
  });

  test('edit, delete and re-edit over several rounds converge', () async {
    final FolderRow folder = await a.history.addFolder('Inbox');
    final CodeRow x = await a.add('x', folderId: folder.id);
    final CodeRow y = await b.add('y');
    await converge();

    // Round 1: both edit x; B moves y into A's folder.
    await a.history.edit(x.id, title: 'x by a');
    await b.history.edit(x.id, title: 'x by b');
    await b.history.moveToFolder(<String>[y.id], folder.id);
    await a.sync(store);
    // Round 2: A deletes the folder while B still edits y in it.
    await a.history.deleteFolder(folder.id);
    await b.history.edit(y.id, note: const Value<String?>('in the folder'));
    await b.sync(store);
    await a.sync(store);
    // Round 3: B deletes x, A restores it later.
    await b.history.delete(<String>[x.id]);
    await b.sync(store);
    await a.sync(store);
    await a.history.restore(<String>[x.id]);
    await converge();

    expect(await a.dump(), await b.dump());
    expect((await a.code(x.id)).deletedAt, isNull);
    final FolderRow gone = await (a.db.select(
      a.db.folders,
    )..where(($FoldersTable f) => f.id.equals(folder.id))).getSingle();
    expect(gone.deletedAt, isNotNull);
  });

  test('tags of the same name made on two devices become one', () async {
    final CodeRow onA = await a.add('a code');
    final CodeRow onB = await b.add('b code');
    final TagRow tagA = await a.history.tag('Work');
    final TagRow tagB = await b.history.tag('work');
    await a.history.setTags(onA.id, <String>{tagA.id});
    await b.history.setTags(onB.id, <String>{tagB.id});
    await converge();

    expect(await a.dump(), await b.dump());
    for (final _Device d in <_Device>[a, b]) {
      final List<TagRow> live = await (d.db.select(
        d.db.tags,
      )..where(($TagsTable t) => t.deletedAt.isNull())).get();
      expect(live, hasLength(1));
      expect(live.single.id, tagA.id);
      expect((await d.history.tagsOf(onA.id)).single.id, tagA.id);
      expect((await d.history.tagsOf(onB.id)).single.id, tagA.id);
    }
  });

  test(
    'a device whose clock runs behind still wins with a later edit',
    () async {
      final _Device ahead = _Device('c', clock, skew: const Duration(hours: 1));
      addTearDown(ahead.db.close);
      final CodeRow code = await ahead.add('skewed');
      await converge(<_Device>[ahead, a]);

      // A's clock says an hour earlier than the row's time, yet A edits after.
      await a.history.edit(code.id, title: 'later on a');
      await converge(<_Device>[ahead, a]);

      expect((await ahead.code(code.id)).title, 'later on a');
      expect(await ahead.dump(), await a.dump());
    },
  );

  test(
    'after a restart an edit still comes after a clock that ran ahead',
    () async {
      final _Device ahead = _Device('e', clock, skew: const Duration(hours: 1));
      addTearDown(ahead.db.close);
      final CodeRow code = await ahead.add('skewed');
      await converge(<_Device>[ahead, a]);
      expect(a.journal.floor, isNotNull, reason: 'the floor is kept');

      // A starts again: a new database object over the same rows, with the
      // journal it kept, and edits before its next sync.
      final AppDatabase restarted = AppDatabase(
        NativeDatabase.memory(),
        clock: () => clock.read(Duration.zero),
      );
      addTearDown(restarted.close);
      restarted.keepClockPast(a.journal.floor!);
      expect(
        restarted.now().isAfter((await a.code(code.id)).updatedAt),
        isTrue,
      );
    },
  );

  test('snapshots replace older files, and a new device catches up', () async {
    final _Device busy = _Device('d', clock, compactAfter: 3);
    addTearDown(busy.db.close);
    for (int i = 0; i < 7; i++) {
      await busy.add('code $i');
      clock.time = clock.time.add(const Duration(minutes: 1));
      await busy.sync(store);
    }
    final List<SyncFileName> names = <SyncFileName>[
      for (final String n in store.files.keys) SyncFileName.parse(n)!,
    ]..sort((SyncFileName x, SyncFileName y) => x.seq.compareTo(y.seq));
    expect(names.first.full, isTrue);
    expect(names.length, lessThan(7));

    final SyncOutcome got = await b.sync(store);
    expect(got.codes, 7);
    expect(await b.dump(), await busy.dump());
  });

  test('a file deleted after the listing is read next time', () async {
    await a.add('one');
    await a.sync(store);
    store.vanishing.add(store.files.keys.single);
    expect((await b.sync(store)).codes, 0);
    expect(b.journal.cursors, isEmpty);
    expect((await b.sync(store)).codes, 1);
  });

  test(
    'a file of a newer version stops the sync and changes nothing',
    () async {
      await a.add('one');
      await a.sync(store);
      final String name = store.files.keys.single;
      final Map<String, Object?> json =
          jsonDecode(store.files[name]!.$1) as Map<String, Object?>;
      json['version'] = syncFormatVersion + 1;
      store.files[name] = (jsonEncode(json), store.files[name]!.$2);

      await expectLater(
        b.sync(store),
        throwsA(
          isA<SyncException>().having(
            (SyncException e) => e.problem,
            'problem',
            SyncProblem.tooNew,
          ),
        ),
      );
      expect(await b.db.select(b.db.codes).get(), isEmpty);
      expect(b.journal.mark, isNull);
    },
  );

  test('a row that points at a row no file brought waits', () async {
    final SyncChangeset orphan = SyncChangeset(
      device: 'device-x',
      platform: 'web',
      seq: 1,
      full: false,
      at: DateTime.utc(2026, 12, 11),
      rows: const <String, List<Map<String, Object?>>>{
        'codes': <Map<String, Object?>>[
          <String, Object?>{
            'id': 'x-1',
            'createdAt': 1765400000000,
            'updatedAt': 1765400000000,
            'deletedAt': null,
            'origin': 'camera',
            'format': 'qrCode',
            'payload': 'p',
            'bytes': null,
            'kind': 'text',
            'title': '',
            'favourite': false,
            'note': null,
            'folderId': 'folder-not-sent',
            'sourceDetail': null,
            'latitude': null,
            'longitude': null,
            'design': null,
          },
        ],
      },
    );
    await expectLater(
      b.engine.exchange(<SyncChangeset>[orphan], mark: null),
      throwsA(
        isA<SyncException>().having(
          (SyncException e) => e.problem,
          'problem',
          SyncProblem.incomplete,
        ),
      ),
    );
    expect(await b.db.select(b.db.codes).get(), isEmpty);
  });

  test('a device that cannot reach the storage keeps its journal', () async {
    await a.add('one');
    store.failing = SyncProblem.offline;
    await expectLater(a.sync(store), throwsA(isA<SyncException>()));
    expect(a.journal.mark, isNull);
    store.failing = null;
    expect((await a.sync(store)).sent, 1);
  });

  group('pictures of the codes', () {
    final Uint8List picture = Uint8List.fromList(<int>[1, 0, 3, 0, 1, 0xA0]);

    test('travel with their codes', () async {
      final CodeRow code = await a.add('pictured', picture: picture);
      await converge();
      expect((await b.code(code.id)).picture, picture);
      final String file = store.files.values.first.$1;
      expect(file, contains('"picture":"${base64Encode(picture)}"'));
    });

    test('a device that keeps none takes none and sends none, and leaves '
        'those of the others', () async {
      final _Device off = _Device('off', clock, keepPictures: false);
      addTearDown(off.db.close);
      final CodeRow code = await a.add('pictured', picture: picture);
      await converge(<_Device>[a, off]);
      expect((await off.code(code.id)).picture, isNull);

      // An edit there goes out without the field.
      await off.history.edit(code.id, title: 'renamed');
      final int before = store.files.length;
      await off.sync(store);
      expect(store.files.length, before + 1);
      final String sent = store.files.entries
          .where(
            (MapEntry<String, (String, DateTime)> f) =>
                f.key.contains('device-off'),
          )
          .last
          .value
          .$1;
      expect(sent, isNot(contains('"picture"')));

      await converge(<_Device>[a, off]);
      final CodeRow onA = await a.code(code.id);
      expect(onA.title, 'renamed');
      expect(onA.picture, picture);
    });

    test('a file from before pictures leaves the picture here', () async {
      final CodeRow code = await a.add('pictured', picture: picture);
      await a.sync(store);
      final Map<String, Object?> old = <String, Object?>{
        ...(await a.code(code.id)).toJson(serializer: const _Epoch()),
        'title': 'from an older version',
        'updatedAt': clock.time
            .add(const Duration(hours: 1))
            .millisecondsSinceEpoch,
      }..remove('picture');
      await store.write(
        const SyncFileName(
          device: 'old',
          seq: 1,
          full: false,
          platform: 'ios',
        ).name,
        SyncChangeset(
          device: 'old',
          platform: 'ios',
          seq: 1,
          full: false,
          at: clock.time,
          rows: <String, List<Map<String, Object?>>>{
            'codes': <Map<String, Object?>>[old],
          },
        ).encode(),
      );
      await a.sync(store);
      final CodeRow onA = await a.code(code.id);
      expect(onA.title, 'from an older version');
      expect(onA.picture, picture);
    });
  });

  group("the engine's details of the codes", () {
    const String details = '{"rotation":180,"version":"2","ecLevel":"L"}';

    test('travel with their codes', () async {
      final CodeRow code = await a.add('read', details: details);
      await converge();
      expect((await b.code(code.id)).details, details);
    });

    test('a file from before them leaves them here', () async {
      final CodeRow code = await a.add('read', details: details);
      await a.sync(store);
      final Map<String, Object?> old = <String, Object?>{
        ...(await a.code(code.id)).toJson(serializer: const _Epoch()),
        'note': 'from an older version',
        'updatedAt': clock.time
            .add(const Duration(hours: 1))
            .millisecondsSinceEpoch,
      }..remove('details');
      await store.write(
        const SyncFileName(
          device: 'old',
          seq: 1,
          full: false,
          platform: 'ios',
        ).name,
        SyncChangeset(
          device: 'old',
          platform: 'ios',
          seq: 1,
          full: false,
          at: clock.time,
          rows: <String, List<Map<String, Object?>>>{
            'codes': <Map<String, Object?>>[old],
          },
        ).encode(),
      );
      await a.sync(store);
      final CodeRow onA = await a.code(code.id);
      expect(onA.note, 'from an older version');
      expect(onA.details, details);
    });
  });

  group('saved batches', () {
    Future<FolderRow> folder(_Device d, String id) => (d.db.select(
      d.db.folders,
    )..where(($FoldersTable f) => f.id.equals(id))).getSingle();

    /// [row] in a file of a version before batches were marked.
    Future<void> fromOld(Map<String, Object?> row) => store.write(
      const SyncFileName(
        device: 'old',
        seq: 1,
        full: false,
        platform: 'ios',
      ).name,
      SyncChangeset(
        device: 'old',
        platform: 'ios',
        seq: 1,
        full: false,
        at: clock.time,
        rows: <String, List<Map<String, Object?>>>{
          'folders': <Map<String, Object?>>[row],
        },
      ).encode(),
    );

    test('travel marked, and ordinary folders stay ordinary', () async {
      final FolderRow batch = await a.history.addFolder(
        'Batch, 12 Dec',
        batch: true,
      );
      final FolderRow work = await a.history.addFolder('Work');
      await converge();
      expect((await folder(b, batch.id)).batch, isTrue);
      expect((await folder(b, work.id)).batch, isFalse);
      expect(store.files.values.first.$1, contains('"batch":true'));
    });

    test('a folder from an older version leaves the mark here', () async {
      final FolderRow batch = await a.history.addFolder(
        'Batch, 12 Dec',
        batch: true,
      );
      await a.sync(store);
      await fromOld(
        <String, Object?>{
          ...(await folder(a, batch.id)).toJson(serializer: const _Epoch()),
          'name': 'Shelf A',
          'updatedAt': clock.time
              .add(const Duration(hours: 1))
              .millisecondsSinceEpoch,
        }..remove('batch'),
      );
      await a.sync(store);
      final FolderRow onA = await folder(a, batch.id);
      expect(onA.name, 'Shelf A');
      expect(onA.batch, isTrue);
    });

    test('a new folder from an older version is an ordinary one', () async {
      final int at = clock.time.millisecondsSinceEpoch;
      await fromOld(<String, Object?>{
        'id': 'old-1',
        'createdAt': at,
        'updatedAt': at,
        'deletedAt': null,
        'name': 'Home',
        'position': 0,
      });
      await a.sync(store);
      expect((await folder(a, 'old-1')).batch, isFalse);
    });
  });

  group('incomingWins', () {
    Map<String, Object?> row(int at, {int? deleted, String title = ''}) =>
        <String, Object?>{
          'id': 'r',
          'updatedAt': at,
          'deletedAt': deleted,
          'title': title,
        };

    test('the later row wins', () {
      expect(incomingWins(row(2), row(1)), isTrue);
      expect(incomingWins(row(1), row(2)), isFalse);
      expect(incomingWins(row(1), null), isTrue);
    });

    test('a deletion wins a tie, then the greater content', () {
      expect(incomingWins(row(5, deleted: 5), row(5)), isTrue);
      expect(incomingWins(row(5), row(5, deleted: 5)), isFalse);
      expect(incomingWins(row(5, title: 'b'), row(5, title: 'a')), isTrue);
      expect(incomingWins(row(5, title: 'a'), row(5, title: 'b')), isFalse);
      expect(incomingWins(row(5), row(5)), isFalse);
    });
  });

  group('format', () {
    test('file names carry the device, number, kind and system', () {
      const SyncFileName name = SyncFileName(
        device: '0b5e-41',
        seq: 12,
        full: true,
        platform: 'ios',
      );
      expect(name.name, 'zxs1.0b5e-41.00000012.full.ios.json');
      final SyncFileName back = SyncFileName.parse(name.name)!;
      expect(
        (back.device, back.seq, back.full, back.platform),
        ('0b5e-41', 12, true, 'ios'),
      );
      expect(SyncFileName.parse('notes.txt'), isNull);
    });

    test('a changeset reads back as written', () {
      final SyncChangeset c = SyncChangeset(
        device: 'd',
        platform: 'web',
        seq: 3,
        full: false,
        at: DateTime.utc(2026, 12, 11, 9),
        rows: const <String, List<Map<String, Object?>>>{
          'tags': <Map<String, Object?>>[
            <String, Object?>{'id': 't', 'updatedAt': 1},
          ],
        },
      );
      final SyncChangeset back = SyncChangeset.decode(c.encode());
      expect(back.seq, 3);
      expect(back.at, c.at);
      expect(back.count, 1);
      expect(back.rows['tags']!.single['id'], 't');
      expect(
        () => SyncChangeset.decode('{"format":"other"}'),
        throwsFormatException,
      );
      // A file cut short is broken, which the engine skips.
      const String badSeq =
          '{"format":"zxscanner-sync","version":1,"device":"d","seq":"3",'
          '"at":1,"rows":{}}';
      for (final String broken in <String>[
        '{"format":"zxscanner-sync","version":1,"rows":{}}',
        badSeq,
      ]) {
        expect(() => SyncChangeset.decode(broken), throwsFormatException);
      }
      expect(
        SyncChangeset.decode(
          '{"format":"zxscanner-sync","version":1,"device":"d","seq":3,'
          '"at":1,"platform":7,"rows":{}}',
        ).platform,
        'unknown',
      );
    });

    test('the journal keeps its marks', () {
      final SyncJournal j = SyncJournal(
        mark: DateTime.utc(2026, 12, 11),
        cursors: const <String, int>{'x': 4},
        seq: 7,
        sinceFull: 2,
      );
      final SyncJournal back = SyncJournal.fromJson(
        jsonDecode(jsonEncode(j.toJson())),
      );
      expect(back.mark, j.mark);
      expect(back.cursors, j.cursors);
      expect((back.seq, back.sinceFull), (7, 2));
      expect(SyncJournal.fromJson('junk').mark, isNull);
    });
  });
}

/// Times as epoch milliseconds, as sync files carry them.
class _Epoch extends ValueSerializer {
  const _Epoch();

  @override
  T fromJson<T>(dynamic json) => throw UnimplementedError();

  @override
  dynamic toJson<T>(T value) => switch (value) {
    final DateTime t => t.toUtc().millisecondsSinceEpoch,
    final Uint8List b => base64Encode(b),
    _ => value,
  };
}
