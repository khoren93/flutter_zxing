import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_zxing/rendering.dart' show PdfFont;
import 'package:intl/intl.dart';

import '../../data/transfer.dart';
import '../../platform/code_maker.dart';
import 'code_table.dart';
import 'codes_json.dart';
import 'codes_pdf.dart';
import 'tables.dart';

/// The kinds of export file.
enum ExportFormat {
  csv('csv', 'text/csv'),
  excel(
    'xlsx',
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  ),
  json('json', 'application/json'),
  backup('json', 'application/json'),
  pdf('pdf', 'application/pdf');

  const ExportFormat(this.extension, this.mimeType);

  final String extension;
  final String mimeType;
}

/// A file made on the device, ready for the share sheet or a save dialog.
typedef ExportFile = ({String name, Uint8List bytes, String mimeType});

/// The file of [codes] in [format]: without [notes], no notes, folders or
/// tags; without [places], no places. A backup takes [backup] and holds
/// everything. A PDF writes the letters its built-in fonts lack in
/// [pdfFont] (see `codesPdf`).
Future<ExportFile> makeExport(
  ExportFormat format, {
  required DateTime now,
  List<TransferCode> codes = const <TransferCode>[],
  Backup? backup,
  bool notes = true,
  bool places = true,
  CodeMaker? maker,
  PdfFont? pdfFont,
}) async {
  final List<TransferCode> chosen = <TransferCode>[
    for (final TransferCode c in codes)
      c.copyWith(withNotes: notes, withPlaces: places, withId: false),
  ];
  final String day = DateFormat('yyyy-MM-dd', 'en_US').format(now.toLocal());
  final String name = format == ExportFormat.backup
      ? 'zxscanner-backup-$day.${format.extension}'
      : 'zxscanner-$day.${format.extension}';
  final Uint8List bytes = switch (format) {
    ExportFormat.csv => utf8.encode(
      writeCsv(codesTable(chosen, notes: notes, places: places)),
    ),
    ExportFormat.excel => writeXlsx(
      codesTable(chosen, notes: notes, places: places),
    ),
    ExportFormat.json => utf8.encode(codesJson(chosen, now)),
    ExportFormat.backup => utf8.encode(
      backupJson(backup ?? Backup(codes: codes), now),
    ),
    ExportFormat.pdf => await codesPdf(
      chosen,
      maker ?? const LibraryCodeMaker(),
      now: now,
      notes: notes,
      font: pdfFont,
    ),
  };
  return (name: name, bytes: bytes, mimeType: format.mimeType);
}

/// What an import file holds.
sealed class ImportRead {
  const ImportRead();
}

/// A ZXScanner backup.
final class BackupRead extends ImportRead {
  const BackupRead(this.backup);

  final Backup backup;
}

/// Codes from a ZXScanner CSV, Excel or JSON file.
final class CodesRead extends ImportRead {
  const CodesRead(this.codes);

  final List<TransferCode> codes;
}

/// A table of another app: its columns are matched before it is read.
final class TableRead extends ImportRead {
  const TableRead(this.rows);

  final List<List<String>> rows;
}

/// Reads the import file [bytes]: an Excel workbook, ZXScanner JSON or a
/// CSV table, by what it holds. Throws [FormatException] when it is none
/// of them or holds nothing.
ImportRead readImport(Uint8List bytes) {
  try {
    if (bytes.length > 4 && bytes[0] == 0x50 && bytes[1] == 0x4B) {
      return _table(readXlsx(bytes), csv: false);
    }
    final String text = utf8
        .decode(bytes, allowMalformed: true)
        .replaceFirst('\uFEFF', '');
    final String start = text.trimLeft();
    if (start.startsWith('{')) {
      return switch (readZxJson(text)) {
        final Backup backup => BackupRead(backup),
        final List<TransferCode> codes => CodesRead(codes),
        _ => throw const FormatException('Not a ZXScanner file'),
      };
    }
    if (start.isEmpty || text.contains('\u0000')) {
      throw const FormatException('Not a table');
    }
    return _table(readCsv(text), csv: true);
  } on FormatException {
    rethrow;
  } on Object catch (e) {
    throw FormatException('Cannot read the file: $e');
  }
}

ImportRead _table(List<List<String>> rows, {required bool csv}) {
  final List<List<String>> kept = <List<String>>[
    for (final List<String> r in rows)
      if (r.any((String c) => c.trim().isNotEmpty)) r,
  ];
  if (kept.isEmpty) {
    throw const FormatException('The table is empty');
  }
  if (ourCodes(kept, csv: csv) case final List<TransferCode> codes) {
    return CodesRead(codes);
  }
  return TableRead(kept);
}
