// A self-check of the database in a browser: CRUD, the deletion mark, tags,
// full-text search and data kept after reopening, with the real sqlite3.wasm
// and drift worker. tool/web_db_check.sh builds it, opens it in Chrome,
// Firefox and Safari, and collects the reports.
import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';

import 'package:drift/drift.dart' show Value;
import 'package:drift_flutter/drift_flutter.dart'
    show MissingBrowserFeature, WasmDatabaseResult;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;
import 'package:zxscanner/data/db/connection.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/library.dart';

Future<void> main() async {
  final List<String> passed = <String>[];
  final List<String> failed = <String>[];
  String storage = '?';

  void check(String name, bool ok) => (ok ? passed : failed).add(name);

  final String dbName =
      'zxscanner_check_${DateTime.now().microsecondsSinceEpoch}';
  try {
    AppDatabase open() => AppDatabase(
      openAppDatabase(
        name: dbName,
        onWebStorage: (WasmDatabaseResult r) => storage =
            '${r.chosenImplementation.name} (missing: ${r.missingFeatures.map((MissingBrowserFeature f) => f.name).join(', ')})',
      ),
    );

    AppDatabase db = open();
    HistoryRepository history = HistoryRepository(db);
    final LibraryRepository library = LibraryRepository(db);

    final CodeRow url = await history.add(
      const NewCode(
        origin: CodeOrigin.camera,
        format: 'qrCode',
        payload: 'https://shop.example.com/item/42',
        title: 'shop.example.com',
      ),
    );
    final CodeRow gtin = await history.add(
      const NewCode(
        origin: CodeOrigin.camera,
        format: 'ean13',
        payload: '5901234123457',
        title: 'Ramen bowl',
      ),
    );
    await history.add(
      const NewCode(
        origin: CodeOrigin.created,
        format: 'qrCode',
        payload: 'WIFI:T:WPA;S:Кофейня Ереван;P:secret;;',
        title: 'Кофейня Ереван',
      ),
    );
    await history.add(
      const NewCode(
        origin: CodeOrigin.image,
        format: 'qrCode',
        payload: 'Crème brûlée',
      ),
    );
    check(
      'create and read',
      (await history.byId(url.id))?.payload == url.payload,
    );

    await history.edit(
      gtin.id,
      favourite: true,
      note: const Value<String?>('kitchen'),
    );
    final CodeRow? edited = await history.byId(gtin.id);
    check('edit', edited?.favourite == true && edited?.note == 'kitchen');
    check('updatedAt moves', !edited!.updatedAt.isBefore(gtin.updatedAt));

    Future<int> count(String q) async =>
        (await history.list(HistoryFilter(query: q))).length;
    check('search: substring of digits', await count('1234') == 1);
    check('search: any case, Latin', await count('RAMEN') == 1);
    check('search: Cyrillic, any case', await count('ЕРЕВАН') == 1);
    check('search: accents ignored', await count('creme brulee') == 1);
    check('search: short word, any case', await count('ер') == 1);
    check('search: note', await count('kitchen') == 1);

    final TagRow tag = await history.tag('Groceries');
    await history.setTags(gtin.id, <String>{tag.id});
    check('search: tags', await count('grocer') == 1);

    await history.delete(<String>[url.id]);
    check(
      'delete hides',
      await history.byId(url.id) == null && await count('example') == 0,
    );
    await history.restore(<String>[url.id]);
    check('restore', await count('example') == 1);

    final StylePresetRow preset = await library.addPreset('Mint', '{}');
    await library.addMyCode(gtin.id);
    check(
      'presets and my codes',
      preset.position == 0 && (await library.watchMyCodes().first).length == 1,
    );

    await db.close();
    db = open();
    history = HistoryRepository(db);
    check(
      'kept after reopening',
      (await history.list()).length == 4 && await count('кофейня') == 1,
    );
    await db.close();
  } catch (e, s) {
    failed.add('error: $e\n$s');
  }

  final String report = jsonEncode(<String, Object>{
    'browser': web.window.navigator.userAgent,
    'storage': storage,
    'passed': passed,
    'failed': failed,
  });
  unawaited(
    web.window
        .fetch(
          '/report'.toJS,
          web.RequestInit(method: 'POST', body: report.toJS),
        )
        .toDart,
  );
  runApp(
    ProviderScope(
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: ColoredBox(
          color: failed.isEmpty
              ? const Color(0xFF0B6B53)
              : const Color(0xFF8F1A14),
          child: Center(
            child: Text(
              '${failed.isEmpty ? 'PASS' : 'FAIL'} ${passed.length}/${passed.length + failed.length}\n$storage\n${failed.join('\n')}',
              style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 18),
            ),
          ),
        ),
      ),
    ),
  );
}
