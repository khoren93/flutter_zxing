import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:zxscanner/data/code_picture.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/scanned.dart';

import 'support.dart';

/// A picture as History keeps one: the modules of a small code.
final Uint8List _picture = ModulePicture(
  11,
  11,
  Uint8List.fromList(<int>[
    for (int i = 0; i < 121; i++)
      if (i % 3 == 0) 1 else 0,
  ]),
).bytes;

NewCode _code(String payload) => NewCode(
  origin: CodeOrigin.camera,
  format: 'qrCode',
  payload: payload,
  picture: _picture,
);

void main() {
  late AppDatabase db;
  late HistoryRepository history;

  setUp(() {
    db = testDatabase();
    history = HistoryRepository(db);
  });

  tearDown(() => db.close());

  Future<CodeRow> row(String id) => (db.select(
    db.codes,
  )..where(($CodesTable c) => c.id.equals(id))).getSingle();

  test('a code keeps its picture as given', () async {
    final CodeRow added = await history.add(_code('a'));
    expect((await history.byId(added.id))!.picture, _picture);
    expect(
      keptSymbol(
        (await history.byId(added.id))!.picture,
        BarcodeFormat.qrCode,
      )?.width,
      11,
    );
  });

  test('the picture goes with the content of a deleted code', () async {
    final CodeRow gone = await history.add(_code('gone'));
    await history.delete(<String>[gone.id]);
    // Undo still has it.
    expect((await row(gone.id)).picture, _picture);
    final DateTime later = db.now().add(const Duration(days: 2));
    expect(await history.purgeDeletedBefore(later), 1);
    expect((await row(gone.id)).picture, isNull);
  });

  test('Clear History and the retention period take the pictures', () async {
    final CodeRow a = await history.add(_code('a'));
    await history.clear();
    expect((await row(a.id)).picture, isNull);

    final CodeRow old = await history.add(_code('old'));
    await history.deleteOlderThan(db.now().add(const Duration(days: 1)));
    expect((await row(old.id)).picture, isNull);
  });

  test('turning pictures off deletes them, and nothing else', () async {
    final CodeRow a = await history.add(_code('a'));
    final CodeRow b = await history.add(_code('b'));
    await history.delete(<String>[b.id]);
    final DateTime changed = (await row(a.id)).updatedAt;

    expect(await history.deletePictures(), 2);
    final CodeRow kept = await row(a.id);
    expect(kept.picture, isNull);
    expect(kept.payload, 'a');
    expect(kept.updatedAt, changed, reason: 'nothing for sync to send');
    expect((await row(b.id)).picture, isNull);
  });

  test('a one-time password keeps no picture: it would hold the secret', () {
    final Barcode otp = Barcode(
      format: BarcodeFormat.qrCode,
      text: 'otpauth://totp/GitHub:anna?secret=JBSWY3DPEHPK3PXP',
      bytes: Uint8List(0),
      position: const BarcodePosition(
        topLeft: Offset.zero,
        topRight: Offset.zero,
        bottomRight: Offset.zero,
        bottomLeft: Offset.zero,
      ),
    );
    expect(
      scannedCode(otp, CodeOrigin.camera, picture: _picture)!.picture,
      isNull,
    );
  });
}
