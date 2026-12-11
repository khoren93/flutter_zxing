import 'package:flutter_test/flutter_test.dart';
import 'package:zxscanner/data/check_ins.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';

import 'support.dart';

void main() {
  late AppDatabase db;
  late HistoryRepository history;
  late CheckInRepository checkIns;
  late String list;

  setUp(() async {
    db = testDatabase();
    history = HistoryRepository(db);
    checkIns = CheckInRepository(db);
    list = (await history.addFolder('Conference · day 1')).id;
    for (final (String payload, String title) in <(String, String)>[
      ('TKT-0042', 'Anna Petrosyan'),
      ('TKT-0043', 'Aram Sargsyan'),
      ('TKT-0044', 'Lilit Hakobyan'),
      // A repeat of a guest is still one guest.
      ('TKT-0042', 'Anna Petrosyan'),
    ]) {
      await history.add(
        NewCode(
          origin: CodeOrigin.camera,
          format: 'qrCode',
          payload: payload,
          title: title,
          folderId: list,
        ),
      );
    }
  });

  tearDown(() => db.close());

  test('a guest on the list is let in once, then flagged', () async {
    final CheckInVerdict first = await checkIns.check(
      list,
      ' TKT-0042 ',
      'phone',
    );
    expect(first.kind, CheckInKind.admitted);
    expect(first.entry!.title, 'Anna Petrosyan');
    expect(first.admission!.device, 'phone');
    expect(await checkIns.progress(list), (done: 1, total: 3));

    final CheckInVerdict again = await checkIns.check(
      list,
      'TKT-0042',
      'tablet',
    );
    expect(again.kind, CheckInKind.already);
    expect(again.admission, isNull);
    expect(again.earlier!.id, first.admission!.id);
    expect(again.earlier!.device, 'phone');
    expect(await checkIns.progress(list), (done: 1, total: 3));
  });

  test('a code not on the list lets nobody in', () async {
    final CheckInVerdict v = await checkIns.check(list, 'TKT-7781-X', 'phone');
    expect(v.kind, CheckInKind.notOnList);
    expect(v.entry, isNull);
    expect(await checkIns.admissions(list), isEmpty);
  });

  test('Undo takes the admission back; the guest may come in again', () async {
    final CheckInVerdict v = await checkIns.check(list, 'TKT-0043', 'phone');
    await checkIns.undo(v.admission!.id);
    expect(await checkIns.progress(list), (done: 0, total: 3));
    // Kept, marked deleted, for sync.
    final CheckInRow row = (await db.select(db.checkIns).get()).single;
    expect(row.deletedAt, isNotNull);
    expect(
      (await checkIns.check(list, 'TKT-0043', 'phone')).kind,
      CheckInKind.admitted,
    );
  });

  test('Admit anyway is written as such', () async {
    final CheckInVerdict outsider = await checkIns.check(
      list,
      'TKT-7781-X',
      'phone',
    );
    final CheckInRow row = await checkIns.admitAnyway(list, outsider, 'phone');
    expect(row.anyway, isTrue);
    expect(row.codeId, isNull);
    expect(row.payload, 'TKT-7781-X');
    // Not a guest of the list, so the count stays.
    expect(await checkIns.progress(list), (done: 0, total: 3));
  });

  test('a code deleted from the folder is off the list', () async {
    final CodeRow aram = (await history.list(
      const HistoryFilter(query: 'Aram'),
    )).single;
    await history.delete(<String>[aram.id]);
    expect(
      (await checkIns.check(list, 'TKT-0043', 'phone')).kind,
      CheckInKind.notOnList,
    );
    expect((await checkIns.progress(list)).total, 2);
  });
}
