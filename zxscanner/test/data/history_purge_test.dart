import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';

void main() {
  test('a deleted code keeps its content for Undo, then loses it', () async {
    DateTime time = DateTime.utc(2026, 12, 6, 9);
    int id = 0;
    final AppDatabase db = AppDatabase(
      NativeDatabase.memory(),
      clock: () => time,
      newId: () => 'id-${++id}',
    );
    addTearDown(db.close);
    final HistoryRepository history = HistoryRepository(db);
    final CodeRow kept = await history.add(
      const NewCode(origin: CodeOrigin.camera, format: 'qrCode', payload: 'a'),
    );
    final CodeRow gone = await history.add(
      const NewCode(
        origin: CodeOrigin.camera,
        format: 'qrCode',
        payload: 'WIFI:S:home;P:secret;;',
        title: 'home',
        note: 'the router',
      ),
    );
    await history.delete(<String>[gone.id]);
    Future<CodeRow> row(String id) => (db.select(
      db.codes,
    )..where(($CodesTable c) => c.id.equals(id))).getSingle();
    final DateTime deletedAt = (await row(gone.id)).updatedAt;

    // Still within Undo: nothing goes.
    expect(await history.purgeDeletedBefore(time), 0);
    expect((await row(gone.id)).payload, 'WIFI:S:home;P:secret;;');

    time = time.add(const Duration(days: 2));
    expect(
      await history.purgeDeletedBefore(time.subtract(const Duration(days: 1))),
      1,
    );
    final CodeRow mark = await row(gone.id);
    expect(mark.payload, '');
    expect(mark.title, '');
    expect(mark.note, isNull);
    expect(mark.deletedAt, isNotNull);
    expect(mark.updatedAt, deletedAt, reason: 'nothing to send again');
    expect((await row(kept.id)).payload, 'a', reason: 'live codes stay');
    // Emptied once only.
    expect(
      await history.purgeDeletedBefore(time.subtract(const Duration(days: 1))),
      0,
    );
  });
}
