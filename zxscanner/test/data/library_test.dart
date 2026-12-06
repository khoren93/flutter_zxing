import 'package:flutter_test/flutter_test.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/library.dart';

import 'support.dart';

void main() {
  late AppDatabase db;
  late LibraryRepository library;
  late HistoryRepository history;

  setUp(() {
    db = testDatabase();
    library = LibraryRepository(db);
    history = HistoryRepository(db);
  });

  tearDown(() => db.close());

  group('style presets', () {
    test('add, edit, list in order and delete', () async {
      final StylePresetRow a = await library.addPreset('Mint', '{"a":1}');
      final StylePresetRow b = await library.addPreset('Ink', '{"b":2}');
      expect(<int>[a.position, b.position], <int>[0, 1]);

      await library.editPreset(a.id, name: 'Mint dots');
      final List<StylePresetRow> list = await library.watchPresets().first;
      expect(list.map((StylePresetRow p) => p.name), <String>[
        'Mint dots',
        'Ink',
      ]);
      expect(list.first.style, '{"a":1}');
      expect(list.first.updatedAt.isAfter(a.updatedAt), isTrue);

      await library.deletePreset(a.id);
      expect(
        (await library.watchPresets().first).map((StylePresetRow p) => p.id),
        <String>[b.id],
      );
      expect(await db.select(db.stylePresets).get(), hasLength(2));
    });
  });

  group('my codes', () {
    Future<CodeRow> code(String payload) => history.add(
      NewCode(origin: CodeOrigin.created, format: 'qrCode', payload: payload),
    );

    test('a code is added once, in order, and can be reordered', () async {
      final CodeRow wifi = await code('WIFI:S:Home;;');
      final CodeRow card = await code('BEGIN:VCARD');
      final MyCodeRow first = await library.addMyCode(wifi.id);
      await library.addMyCode(card.id);
      expect((await library.addMyCode(wifi.id)).id, first.id);

      List<String> payloads(List<(MyCodeRow, CodeRow)> l) => <String>[
        for (final (MyCodeRow _, CodeRow c) in l) c.payload,
      ];
      expect(payloads(await library.watchMyCodes().first), <String>[
        'WIFI:S:Home;;',
        'BEGIN:VCARD',
      ]);

      final List<(MyCodeRow, CodeRow)> mine = await library
          .watchMyCodes()
          .first;
      await library.reorderMyCodes(<String>[mine[1].$1.id, mine[0].$1.id]);
      expect(payloads(await library.watchMyCodes().first), <String>[
        'BEGIN:VCARD',
        'WIFI:S:Home;;',
      ]);
    });

    test('removing keeps the code in History', () async {
      final CodeRow wifi = await code('WIFI:S:Home;;');
      final MyCodeRow mine = await library.addMyCode(wifi.id);
      await library.removeMyCode(mine.id);
      expect(await library.watchMyCodes().first, isEmpty);
      expect(await history.byId(wifi.id), isNotNull);
    });

    test('deleting the code in History takes it out of My codes', () async {
      final CodeRow wifi = await code('WIFI:S:Home;;');
      await library.addMyCode(wifi.id);
      await history.delete(<String>[wifi.id]);
      expect(await library.watchMyCodes().first, isEmpty);
      final MyCodeRow row = await db.select(db.myCodes).getSingle();
      expect(row.deletedAt, isNotNull);
    });
  });
}
