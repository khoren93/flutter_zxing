import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'tables.dart';

export 'tables.dart';

part 'database.g.dart';

/// The app's database: History, folders, tags, styles and My codes.
///
/// Every synced row keeps a UUID, `createdAt`, `updatedAt` and a deletion
/// mark; deleting marks the row and keeps it, so a later sync can carry the
/// deletion to other devices.
@DriftDatabase(
  tables: <Type>[Codes, Folders, Tags, CodeTags, StylePresets, MyCodes],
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

  /// Now, in UTC with millisecond precision, as rows store it.
  DateTime now() => DateTime.fromMillisecondsSinceEpoch(
    _clock().toUtc().millisecondsSinceEpoch,
    isUtc: true,
  );

  /// A new row id.
  String newId() => _newId();

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) => m.createAll(),
    beforeOpen: (OpeningDetails details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
