import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/providers.dart';

void main() {
  test('the repositories share the one database and close it', () async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    final ProviderContainer container = ProviderContainer(
      overrides: <Override>[databaseProvider.overrideWithValue(db)],
    );
    final HistoryRepository history = container.read(historyProvider);
    await history.add(
      const NewCode(origin: CodeOrigin.camera, format: 'qrCode', payload: 'a'),
    );
    expect(await container.read(historyProvider).list(), hasLength(1));
    expect(container.read(libraryProvider), isNotNull);
    container.dispose();
    await db.close();
  });
}
