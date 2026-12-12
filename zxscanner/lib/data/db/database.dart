import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'database.steps.dart';
import 'tables.dart';

export 'tables.dart';

part 'database.g.dart';

/// Marks the folders that batch scans made, for databases from before
/// folders had the mark (schema 6).
///
/// A batch scan makes its folder, then puts all its codes in at once from
/// the camera, a moment later. A folder is taken for a batch when camera
/// codes came into it within ten minutes of its making, and either it
/// still has the name a batch gets ("Batch, …" in English, Russian or
/// Armenian) or at least two of those codes came in within one second,
/// as one save. A batch renamed and saved with one code, or one whose
/// codes all went elsewhere, stays an ordinary folder.
const String markBatchesSql = '''
UPDATE folders SET batch = 1 WHERE id IN (
  SELECT f.id FROM folders f
    INNER JOIN codes c ON c.folder_id = f.id
  WHERE c.origin = 'camera'
    AND c.created_at >= f.created_at
    AND c.created_at <= f.created_at + 600000
  GROUP BY f.id
  HAVING f.name GLOB 'Batch, *' OR f.name GLOB 'Пакет, *'
    OR f.name GLOB 'Փաթեթ, *'
    OR (count(*) >= 2 AND max(c.created_at) - min(c.created_at) <= 1000)
)''';

/// The app's database: History, folders, tags, styles, My codes, the
/// settings, check-ins and the answers of online services.
///
/// Every synced row keeps a UUID, `createdAt`, `updatedAt` and a deletion
/// mark; deleting marks the row and keeps it, so a later sync can carry the
/// deletion to other devices.
@DriftDatabase(
  tables: <Type>[
    Codes,
    Folders,
    Tags,
    CodeTags,
    StylePresets,
    MyCodes,
    SettingsEntries,
    CheckIns,
    OnlineFacts,
  ],
  include: <String>{'search.drift'},
)
class AppDatabase extends _$AppDatabase {
  /// A database over [executor]. [clock] and [newId] are replaced in tests.
  AppDatabase(
    super.executor, {
    DateTime Function()? clock,
    String Function()? newId,
  }) : _clock = clock ?? DateTime.now,
       _newId = newId ?? const Uuid().v4;

  final DateTime Function() _clock;
  final String Function() _newId;
  int _floor = 0;

  /// Now, in UTC with millisecond precision, as rows store it; never before
  /// the moment [keepClockPast] was given.
  DateTime now() {
    final int wall = _clock().toUtc().millisecondsSinceEpoch;
    return DateTime.fromMillisecondsSinceEpoch(
      wall < _floor ? _floor : wall,
      isUtc: true,
    );
  }

  /// Keeps [now] at or after [moment]. Sync merges rows by `updatedAt`:
  /// after it has seen a change stamped by another device whose clock runs
  /// ahead, an edit made here must still be the later one.
  void keepClockPast(DateTime moment) {
    final int ms = moment.toUtc().millisecondsSinceEpoch;
    if (ms > _floor) {
      _floor = ms;
    }
  }

  /// The moment [now] stays at or after, as [keepClockPast] last set it;
  /// `null` when never set. Sync keeps it between launches.
  DateTime? get clockFloor => _floor == 0
      ? null
      : DateTime.fromMillisecondsSinceEpoch(_floor, isUtc: true);

  /// A new row id.
  String newId() => _newId();

  @override
  int get schemaVersion => 7;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) => m.createAll(),
    onUpgrade: stepByStep(
      // 2: the settings, kept between launches.
      from1To2: (Migrator m, Schema2 schema) => m.createTable(schema.settings),
      // 3: check-ins at the door, from a folder as the list.
      from2To3: (Migrator m, Schema3 schema) => m.createTable(schema.checkIns),
      // 4: online facts kept for later, without the internet.
      from3To4: (Migrator m, Schema4 schema) =>
          m.createTable(schema.onlineFacts),
      // 5: the picture of each code as it was scanned.
      from4To5: (Migrator m, Schema5 schema) =>
          m.addColumn(schema.codes, schema.codes.picture),
      // 6: saved batches told from other folders.
      from5To6: (Migrator m, Schema6 schema) async {
        await m.addColumn(schema.folders, schema.folders.batch);
        await customStatement(markBatchesSql);
      },
      // 7: what the engine told of a scanned code, from now on.
      from6To7: (Migrator m, Schema7 schema) =>
          m.addColumn(schema.codes, schema.codes.details),
    ),
    beforeOpen: (OpeningDetails details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
