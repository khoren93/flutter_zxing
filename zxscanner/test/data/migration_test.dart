import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';

import 'generated/schema.dart';
import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;
import 'generated/schema_v3.dart' as v3;
import 'generated/schema_v4.dart' as v4;
import 'generated/schema_v5.dart' as v5;
import 'generated/schema_v6.dart' as v6;
import 'generated/schema_v7.dart' as v7;
import 'support.dart';

// The schema of every released version is kept in drift_schemas/app/. When
// the schema changes: raise AppDatabase.schemaVersion, run
// `dart run drift_dev make-migrations`, write the step, and add the new
// version to `versions` below.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  const List<int> versions = <int>[1, 2, 3, 4, 5, 6, 7];

  test('the code makes the schema of its version', () async {
    final AppDatabase db = testDatabase(
      (await verifier.schemaAt(versions.last)).newConnection(),
    );
    await verifier.migrateAndValidate(db, versions.last);
    await db.close();
  });

  for (final int from in versions) {
    test('opens a database of schema v$from and keeps its rows', () async {
      final InitializedSchema schema = await verifier.schemaAt(from);
      final GeneratedDatabase old = switch (from) {
        1 => v1.DatabaseAtV1(schema.newConnection()),
        2 => v2.DatabaseAtV2(schema.newConnection()),
        3 => v3.DatabaseAtV3(schema.newConnection()),
        4 => v4.DatabaseAtV4(schema.newConnection()),
        5 => v5.DatabaseAtV5(schema.newConnection()),
        6 => v6.DatabaseAtV6(schema.newConnection()),
        _ => v7.DatabaseAtV7(schema.newConnection()),
      };
      await old.customStatement(
        'INSERT INTO codes (id, created_at, updated_at, origin, format, '
        "payload, title) VALUES ('c1', 1, 1, 'camera', 'qrCode', "
        "'https://example.com', 'example.com')",
      );
      await old.close();

      final AppDatabase db = testDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, versions.last);
      final CodeRow code = (await db.select(db.codes).get()).single;
      expect(code.payload, 'https://example.com');
      // drift_dev 2.35 leaves the triggers on `codes` that write the search
      // index out of the generated schema_v1.dart (they are in the JSON
      // dump and in real databases), so the old database here has no index
      // rows: write them as a migration that touches search would.
      await HistoryRepository(db).rebuildSearch();
      final List<CodeRow> found = await HistoryRepository(db)
          .list(const HistoryFilter(query: 'example'));
      expect(found.single.id, 'c1');
      await db.close();
    });
  }

  test('v1 to v2 adds the settings, which keep what is written', () async {
    final InitializedSchema schema = await verifier.schemaAt(1);
    final AppDatabase db = testDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, versions.last);
    await db
        .into(db.settingsEntries)
        .insert(SettingsEntriesCompanion.insert(key: 'theme', value: '"dark"'));
    expect((await db.select(db.settingsEntries).get()).single.value, '"dark"');
    await db.close();
  });

  test('v2 to v3 adds the check-ins, which keep who came in', () async {
    final InitializedSchema schema = await verifier.schemaAt(2);
    final AppDatabase db = testDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, versions.last);
    final FolderRow list = await HistoryRepository(db).addFolder('Guests');
    await db
        .into(db.checkIns)
        .insert(
          CheckInsCompanion.insert(
            id: 'k1',
            createdAt: db.now(),
            updatedAt: db.now(),
            folderId: list.id,
            payload: 'TKT-0042',
            device: 'phone',
          ),
        );
    expect((await db.select(db.checkIns).get()).single.payload, 'TKT-0042');
    await db.close();
  });

  test('v3 to v4 adds the kept online facts', () async {
    final InitializedSchema schema = await verifier.schemaAt(3);
    final AppDatabase db = testDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, versions.last);
    await db
        .into(db.onlineFacts)
        .insert(
          OnlineFactsCompanion.insert(key: 'product:1', fetchedAt: db.now()),
        );
    expect((await db.select(db.onlineFacts).get()).single.value, equals(null));
    await db.close();
  });

  test('v4 to v5 adds the pictures of the codes, none to begin', () async {
    final InitializedSchema schema = await verifier.schemaAt(4);
    final v4.DatabaseAtV4 old = v4.DatabaseAtV4(schema.newConnection());
    await old.customStatement(
      'INSERT INTO codes (id, created_at, updated_at, origin, format, '
      "payload) VALUES ('c1', 1, 1, 'camera', 'code128', 'LOT-42')",
    );
    await old.close();
    final AppDatabase db = testDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, versions.last);
    final HistoryRepository history = HistoryRepository(db);
    expect((await history.byId('c1'))!.picture, equals(null));
    final CodeRow added = await history.add(
      NewCode(
        origin: CodeOrigin.camera,
        format: 'qrCode',
        picture: Uint8List.fromList(<int>[1, 0, 1, 0, 1, 0x80]),
      ),
    );
    expect((await history.byId(added.id))!.picture, <int>[1, 0, 1, 0, 1, 0x80]);
    await db.close();
  });

  test('v5 to v6 marks the folders batch scans made, and no other', () async {
    final InitializedSchema schema = await verifier.schemaAt(5);
    final v5.DatabaseAtV5 old = v5.DatabaseAtV5(schema.newConnection());
    // Times in ms: a folder made at 1 000 000, its codes a moment later.
    const int at = 1000000;
    Future<void> folder(String id, String name) => old.customStatement(
      'INSERT INTO folders (id, created_at, updated_at, name) '
      "VALUES ('$id', $at, $at, '$name')",
    );
    Future<void> code(String id, String folder, int time, [String? from]) =>
        old.customStatement(
          'INSERT INTO codes (id, created_at, updated_at, origin, format, '
          "payload, folder_id) VALUES ('$id', $time, $time, "
          "'${from ?? 'camera'}', 'code128', '$id', '$folder')",
        );
    // Batches by their names, in the app's three languages.
    await folder('en', 'Batch, Dec 8, 2026, 14:32');
    await code('en1', 'en', at + 4000);
    await folder('ru', 'Пакет, 8 дек. 2026 г., 14:32');
    await code('ru1', 'ru', at + 4000);
    await folder('hy', 'Փաթեթ, 8 դեկ, 2026, 14:32');
    await code('hy1', 'hy', at + 4000);
    // A batch renamed: two codes saved in one go.
    await folder('shelf', 'Shelf A');
    await code('s1', 'shelf', at + 2000);
    await code('s2', 'shelf', at + 2003);
    // A folder made, then a code scanned and moved into it.
    await folder('work', 'Work');
    await code('w1', 'work', at + 30000);
    // Codes in a folder from before it was made.
    await folder('old', 'Batch, old');
    await code('o1', 'old', at - 5000);
    // A picture's codes: not the camera.
    await folder('pics', 'Receipts');
    await code('p1', 'pics', at + 1000, 'image');
    await code('p2', 'pics', at + 1001, 'image');
    // A batch with no codes left: nothing tells it apart.
    await folder('empty', 'Batch, empty');
    await old.close();

    final AppDatabase db = testDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, versions.last);
    final Map<String, bool> marked = <String, bool>{
      for (final FolderRow f in await db.select(db.folders).get())
        f.id: f.batch,
    };
    expect(marked, <String, bool>{
      'en': true,
      'ru': true,
      'hy': true,
      'shelf': true,
      'work': false,
      'old': false,
      'pics': false,
      'empty': false,
    });
    // A new folder is an ordinary one; a batch scan's is marked.
    final HistoryRepository history = HistoryRepository(db);
    expect((await history.addFolder('Home')).batch, isFalse);
    expect((await history.addFolder('Batch', batch: true)).batch, isTrue);
    await db.close();
  });

  test("v6 to v7 keeps the codes, without the engine's details", () async {
    final InitializedSchema schema = await verifier.schemaAt(6);
    final v6.DatabaseAtV6 old = v6.DatabaseAtV6(schema.newConnection());
    await old.customStatement(
      'INSERT INTO codes (id, created_at, updated_at, origin, format, '
      "payload, picture) VALUES ('c1', 1, 1, 'camera', 'qrCode', 'LOT-42', "
      "x'01000100')",
    );
    await old.close();
    final AppDatabase db = testDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, versions.last);
    final HistoryRepository history = HistoryRepository(db);
    final CodeRow kept = (await history.byId('c1'))!;
    expect(kept.payload, 'LOT-42');
    expect(kept.picture, <int>[1, 0, 1, 0]);
    expect(kept.details, equals(null));
    const String details = '{"rotation":0,"version":"1","ecLevel":"M"}';
    final CodeRow added = await history.add(
      const NewCode(
        origin: CodeOrigin.camera,
        format: 'qrCode',
        payload: 'new',
        details: details,
      ),
    );
    expect((await history.byId(added.id))!.details, details);
    await db.close();
  });

  test('a database the app made has every search trigger', () async {
    final AppDatabase db = testDatabase();
    final List<String> triggers = <String>[
      for (final QueryRow r
          in await db
              .customSelect(
                "SELECT name FROM sqlite_master WHERE type = 'trigger' "
                'ORDER BY name',
              )
              .get())
        r.read<String>('name'),
    ];
    expect(triggers, <String>[
      'code_tags_search_delete',
      'code_tags_search_insert',
      'code_tags_search_update',
      'codes_search_delete',
      'codes_search_insert',
      'codes_search_update',
      'tags_search_update',
    ]);
    await db.close();
  });
}
