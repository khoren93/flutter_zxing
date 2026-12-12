import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/library.dart';
import 'package:zxscanner/data/transfer.dart';
import 'package:zxscanner/features/transfer/code_table.dart';
import 'package:zxscanner/features/transfer/codes_json.dart';
import 'package:zxscanner/features/transfer/tables.dart';
import 'package:zxscanner/features/transfer/transfer_files.dart';

import '../support/fake_code_maker.dart';
import 'support.dart';

/// The picture of a scanned code, as History keeps it.
final Uint8List _picture = Uint8List.fromList(<int>[1, 0, 2, 0, 2, 0x90]);

/// What the engine told of a scanned code, as History keeps it.
const String _details =
    '{"rotation":90,"version":"4","ecLevel":"M","aim":"]Q1","mirrored":true}';

/// A History with a bit of everything: repeats, a favourite, a note, a
/// folder, tags, a place, bytes, a picture, a created code with its design,
/// text that needs quoting, a control character and a formula-looking
/// payload.
Future<void> _seed(AppDatabase db) async {
  final HistoryRepository h = HistoryRepository(db);
  final FolderRow work = await h.addFolder('Work');
  await h.addFolder('Empty folder');
  final TagRow office = await h.tag('office');
  await h.tag('unused');
  final CodeRow link = await h.add(
    NewCode(
      origin: CodeOrigin.camera,
      format: 'qrCode',
      payload: 'https://pub.dev',
      kind: 'url',
      title: 'pub.dev',
      note: 'Line one\nline "two", with a comma',
      latitude: 40.1811,
      longitude: 44.5136,
      picture: _picture,
      details: _details,
    ),
  );
  await h.edit(link.id, favourite: true, folderId: Value<String?>(work.id));
  await h.setTags(link.id, <String>{office.id, (await h.tag('Тег')).id});
  for (int i = 0; i < 2; i++) {
    await h.add(
      const NewCode(
        origin: CodeOrigin.image,
        format: 'ean13',
        payload: '5901234123457',
        kind: 'product',
        title: '5901234123457',
        sourceDetail: 'shelf.png',
      ),
    );
  }
  await h.add(
    NewCode(
      origin: CodeOrigin.camera,
      format: 'dataMatrix',
      payload: '\u001d0109501101530003',
      bytes: Uint8List.fromList(<int>[0, 1, 2, 255]),
      kind: 'binary',
      title: '=SUM(A1:A2) _x0041_',
    ),
  );
  final CodeRow made = await h.add(
    const NewCode(
      origin: CodeOrigin.created,
      format: 'qrCode',
      payload: 'WIFI:S:Home;T:WPA;P:secret;;',
      kind: 'wifi',
      title: 'Home',
      design: '{"color":"#000000"}',
    ),
  );
  final LibraryRepository library = LibraryRepository(db);
  await library.addMyCode(made.id);
  await library.addPreset('Mint', '{"a":1}');
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase from;
  late AppDatabase to;

  setUp(() async {
    from = testDatabase();
    to = testDatabase();
    await _seed(from);
  });

  tearDown(() async {
    await from.close();
    await to.close();
  });

  final DateTime now = DateTime.utc(2026, 12, 11, 10);

  /// The codes of [db] as a file carries them, without the ids.
  Future<List<TransferCode>> codesOf(
    AppDatabase db, {
    bool notes = true,
    bool places = true,
    bool full = true,
  }) async => <TransferCode>[
    for (final TransferCode c in await TransferRepository(db).codes())
      TransferCode(
        payload: c.payload,
        format: c.format,
        createdAt: c.createdAt,
        origin: c.origin,
        kind: c.kind,
        title: c.title,
        bytes: c.bytes,
        favourite: c.favourite,
        note: notes ? c.note : null,
        folder: notes ? c.folder : null,
        tags: notes ? c.tags : const <String>[],
        latitude: places ? c.latitude : null,
        longitude: places ? c.longitude : null,
        sourceDetail: full ? c.sourceDetail : null,
        design: full ? c.design : null,
        picture: full ? c.picture : null,
        details: full ? c.details : null,
      ),
  ];

  Future<ImportSummary> importInto(AppDatabase db, Uint8List bytes) {
    final TransferRepository repo = TransferRepository(db);
    return switch (readImport(bytes)) {
      BackupRead(:final Backup backup) => repo.restore(backup),
      CodesRead(:final List<TransferCode> codes) => repo.importCodes(codes),
      TableRead() => throw StateError('read as another app'),
    };
  }

  Future<Uint8List> export(
    ExportFormat format, {
    bool notes = true,
    bool places = true,
  }) async {
    final TransferRepository repo = TransferRepository(from);
    final ExportFile file = await makeExport(
      format,
      now: now,
      codes: await repo.codes(),
      backup: format == ExportFormat.backup ? await repo.backup() : null,
      notes: notes,
      places: places,
      maker: FakeCodeMaker(),
    );
    return file.bytes;
  }

  group('round trip', () {
    for (final ExportFormat format in <ExportFormat>[
      ExportFormat.csv,
      ExportFormat.excel,
      ExportFormat.json,
    ]) {
      test('${format.name}: export, import, the same codes', () async {
        final Uint8List bytes = await export(format);
        final ImportSummary first = await importInto(to, bytes);
        expect(first, (added: 5, skipped: 0));
        final bool full = format == ExportFormat.json;
        expect(await codesOf(to, full: full), await codesOf(from, full: full));

        // Twice is safe: everything is skipped.
        expect(await importInto(to, bytes), (added: 0, skipped: 5));
        expect(await TransferRepository(to).count(), 5);
      });
    }

    test('backup: codes, folders, tags, styles and My codes', () async {
      final Uint8List bytes = await export(ExportFormat.backup);
      expect(await importInto(to, bytes), (added: 5, skipped: 0));
      expect(await codesOf(to), await codesOf(from));

      final Backup a = await TransferRepository(from).backup();
      final Backup b = await TransferRepository(to).backup();
      expect(b.folders, a.folders);
      expect(b.tags, a.tags);
      expect(b.styles, a.styles);
      expect(b.myCodes, hasLength(1));
      final TransferCode mine = b.codes.firstWhere(
        (TransferCode c) => c.id == b.myCodes.single,
      );
      expect(mine.title, 'Home');

      expect(await importInto(to, bytes), (added: 0, skipped: 5));
      final Backup again = await TransferRepository(to).backup();
      expect(again.styles, hasLength(1));
      expect(again.myCodes, hasLength(1));
      expect(again.folders, a.folders);
    });

    test('pictures travel in JSON and backups, not in tables', () async {
      final String backup = utf8.decode(await export(ExportFormat.backup));
      expect(backup, contains('"picture": "${base64Encode(_picture)}"'));
      expect(
        utf8.decode(await export(ExportFormat.json)),
        contains('"picture"'),
      );
      expect(
        utf8.decode(await export(ExportFormat.csv)),
        isNot(contains(base64Encode(_picture))),
      );

      // Restored with pictures off, none is kept.
      final Backup read = readZxJson(backup) as Backup;
      expect(
        read.codes.where((TransferCode c) => c.picture != null),
        hasLength(1),
      );
      await TransferRepository(to).restore(read, pictures: false);
      expect(
        (await TransferRepository(
          to,
        ).codes()).map((TransferCode c) => c.picture),
        everyElement(isNull),
      );
    });

    test("the engine's details travel in JSON and backups", () async {
      final String backup = utf8.decode(await export(ExportFormat.backup));
      // An object in the file, not text holding one.
      expect(backup, contains('"details": {'));
      expect(backup, contains('"aim": "]Q1"'));
      expect(
        utf8.decode(await export(ExportFormat.json)),
        contains('"details": {'),
      );
      expect(
        utf8.decode(await export(ExportFormat.csv)),
        isNot(contains(']Q1')),
      );

      await TransferRepository(to).restore(readZxJson(backup) as Backup);
      final CodeRow link = (await to.select(to.codes).get()).firstWhere(
        (CodeRow c) => c.payload == 'https://pub.dev',
      );
      expect(link.details, _details);
    });

    test('a file from before details, or with broken ones, reads without '
        'them', () {
      final Object read = readZxJson(
        '{"app":"ZXScanner","type":"codes","version":1,"codes":['
        '{"text":"a","format":"qrCode"},'
        '{"text":"b","format":"qrCode","details":"4-M"}]}',
      );
      expect(
        (read as List<TransferCode>).map((TransferCode c) => c.details),
        <String?>[null, null],
      );
    });

    test('saved batches stay batches in JSON and backups', () async {
      final HistoryRepository h = HistoryRepository(from);
      final FolderRow batch = await h.addFolder('Shelf A', batch: true);
      for (final String text in <String>['A-1', 'B-2']) {
        await h.add(
          NewCode(
            origin: CodeOrigin.camera,
            format: 'code128',
            payload: text,
            folderId: batch.id,
          ),
        );
      }
      Future<Map<String, bool>> marks(AppDatabase db) async => <String, bool>{
        for (final FolderRow f in await db.select(db.folders).get())
          f.name: f.batch,
      };

      final String backup = utf8.decode(await export(ExportFormat.backup));
      expect(backup, contains('"batch": true'));
      await TransferRepository(to).restore(readZxJson(backup) as Backup);
      expect(await marks(to), <String, bool>{
        'Work': false,
        'Empty folder': false,
        'Shelf A': true,
      });

      // A list of codes carries the mark too.
      final AppDatabase other = testDatabase();
      addTearDown(other.close);
      await importInto(other, await export(ExportFormat.json));
      expect(await marks(other), <String, bool>{
        'Work': false,
        'Shelf A': true,
      });

      // A folder that was there before stays as it is.
      final AppDatabase third = testDatabase();
      addTearDown(third.close);
      await HistoryRepository(third).addFolder('Shelf A');
      await importInto(third, await export(ExportFormat.json));
      expect((await marks(third))['Shelf A'], isFalse);
    });

    test('a file from before batches reads its folders as ordinary', () async {
      final Object read = readZxJson(
        '{"app":"ZXScanner","type":"backup","version":1,"folders":["Batch"],'
        '"codes":[{"text":"a","format":"qrCode","folder":"Batch"}]}',
      );
      expect((read as Backup).codes.single.batch, isFalse);
      await TransferRepository(to).restore(read);
      expect((await to.select(to.folders).get()).single.batch, isFalse);
    });

    test('a file from before pictures reads without them', () {
      final Object read = readZxJson(
        '{"app":"ZXScanner","type":"codes","version":1,'
        '"codes":[{"text":"a","format":"qrCode"}]}',
      );
      expect((read as List<TransferCode>).single.picture, isNull);
    });

    test('without notes and places the file carries neither', () async {
      final Uint8List bytes = await export(
        ExportFormat.csv,
        notes: false,
        places: false,
      );
      expect(bytes.sublist(0, 3), <int>[0xEF, 0xBB, 0xBF]);
      final String csv = utf8.decode(bytes);
      expect(csv, startsWith('Text,Format,Kind,Title,Date,Origin,Favourite,'));
      expect(csv, isNot(contains('Line one')));
      expect(csv, isNot(contains('40.1811')));
      await importInto(to, bytes);
      expect(
        await codesOf(to, full: false),
        await codesOf(from, notes: false, places: false, full: false),
      );
    });

    test('CSV guards cells against formulas and reads them back', () async {
      final String csv = utf8.decode(await export(ExportFormat.csv));
      expect(csv, contains("'=SUM(A1:A2)"));
      expect(unguardCsv("'=SUM(A1:A2)"), '=SUM(A1:A2)');
      expect(unguardCsv("''=x"), "'=x");
      expect(unguardCsv("'plain"), "'plain");
      expect(unguardCsv('-12'), '-12');
    });

    test('PDF is a document of pages', () async {
      final Uint8List pdf = await export(ExportFormat.pdf);
      final String head = latin1.decode(pdf.sublist(0, 8));
      expect(head, '%PDF-1.4');
      expect(latin1.decode(pdf), contains('/Count 1'));
      expect(latin1.decode(pdf), endsWith('%%EOF\n'));
    });
  });

  group('other apps', () {
    test('a CSV with its own columns is matched and read', () async {
      const String csv =
          'Date;Barcode type;Content;Comment\r\n'
          '2026-12-01 10:00:00;QR_CODE;https://example.com/a;first\r\n'
          '12/02/2026 9:30:00 AM;EAN_13;4006381333931;\r\n'
          ';;;\r\n'
          '1764583200;CODE_128;LOT-1;\r\n';
      final ImportRead read = readImport(utf8.encode(csv));
      expect(read, isA<TableRead>());
      final List<List<String>> rows = (read as TableRead).rows;
      final ColumnMatch match = guessColumns(rows);
      expect(match, const ColumnMatch(text: 2, format: 1, date: 0, note: 3));
      final List<TransferCode> codes = otherCodes(rows, match);
      expect(codes.map((TransferCode c) => c.format), <String>[
        'qrCode',
        'ean13',
        'code128',
      ]);
      expect(codes.first.kind, 'url');
      expect(codes.first.title, 'example.com');
      expect(codes.first.note, 'first');
      expect(codes.first.origin, CodeOrigin.imported);
      expect(codes[1].kind, 'product');
      expect(codes[1].createdAt, DateTime(2026, 12, 2, 9, 30).toUtc());
      expect(
        codes[2].createdAt,
        DateTime.fromMillisecondsSinceEpoch(1764583200000, isUtc: true),
      );

      final TransferRepository repo = TransferRepository(to);
      expect(await repo.importCodes(codes), (added: 3, skipped: 0));
      expect(await repo.importCodes(codes), (added: 0, skipped: 3));
    });

    test('without a date, the same text and format is skipped', () async {
      final List<TransferCode> codes = otherCodes(<List<String>>[
        <String>['ABC-1'],
        <String>['ABC-1'],
        <String>['4006381333931'],
      ], const ColumnMatch(text: 0, header: false));
      expect(codes.every((TransferCode c) => c.createdAt == null), isTrue);
      expect(await TransferRepository(to).importCodes(codes), (
        added: 2,
        skipped: 1,
      ));
    });

    test('an Excel workbook of another app, with shared strings', () {
      final Uint8List ours = writeXlsx(<List<Object?>>[
        <Object?>['Code', 'Scanned'],
        <Object?>['A-1', 46000.5],
      ]);
      final List<List<String>> rows = readXlsx(ours);
      expect(rows, <List<String>>[
        <String>['Code', 'Scanned'],
        <String>['A-1', '46000.5'],
      ]);
      expect(parseDate('46000.5'), DateTime(2025, 12, 9, 12).toUtc());
    });

    test('a file that is no table is refused', () {
      expect(
        () => readImport(Uint8List.fromList(<int>[0x50, 0x4B, 3, 4, 0, 0])),
        throwsFormatException,
      );
      expect(() => readImport(utf8.encode('{"a":1}')), throwsFormatException);
      expect(() => readImport(utf8.encode('  ')), throwsFormatException);
    });

    test('format names of other apps', () {
      expect(formatNameOf('DATA_MATRIX', ''), 'dataMatrix');
      expect(formatNameOf('PDF_417', ''), 'pdf417');
      expect(formatNameOf('RSS_EXPANDED', ''), 'dataBarExpanded');
      expect(formatNameOf('Code 39', ''), 'code39');
      expect(formatNameOf(null, '12345670'), 'ean8');
      expect(formatNameOf('nonsense', 'hello'), 'qrCode');
    });
  });

  group('export scope', () {
    test('codes of ids, newest first, with folder and tags', () async {
      final TransferRepository repo = TransferRepository(from);
      final List<TransferCode> all = await repo.codes();
      expect(all, hasLength(5));
      expect(await repo.count(), 5);
      final TransferCode link = all.last;
      expect(link.folder, 'Work');
      expect(link.tags, <String>['office', 'Тег']);
      final List<TransferCode> some = await repo.codes(<String>[
        all.last.id!,
        all.first.id!,
      ]);
      expect(some.map((TransferCode c) => c.id), <String?>[
        all.first.id,
        all.last.id,
      ]);
    });
  });
}
