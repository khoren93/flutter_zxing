import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:zxscanner/data/db/database.dart';

/// A database in memory whose clock moves 1 s on every reading and whose
/// ids count up, so tests can tell the order of changes.
AppDatabase testDatabase([QueryExecutor? executor]) {
  DateTime time = DateTime.utc(2026, 12, 6, 9);
  int id = 0;
  return AppDatabase(
    executor ?? NativeDatabase.memory(),
    clock: () => time = time.add(const Duration(seconds: 1)),
    newId: () => 'id-${++id}',
  );
}
