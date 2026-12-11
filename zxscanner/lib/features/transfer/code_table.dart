import 'dart:convert';
import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';
import 'package:flutter_zxing/content.dart';
import 'package:intl/intl.dart';

import '../../data/db/tables.dart';
import '../../data/history.dart';
import '../../data/scanned.dart';
import '../../data/transfer.dart';
import 'tables.dart';

/// The columns of ZXScanner's CSV and Excel files, named in the first row.
/// The names stay English in every language, so a file reads back on any
/// device.
enum CodeColumn {
  text('Text'),
  format('Format'),
  kind('Kind'),
  title('Title'),
  date('Date'),
  origin('Origin'),
  favourite('Favourite'),
  note('Note'),
  folder('Folder'),
  tags('Tags'),
  latitude('Latitude'),
  longitude('Longitude'),
  bytes('Bytes');

  const CodeColumn(this.header);

  /// The name in the first row.
  final String header;
}

/// Tags share one cell, split by this.
const String _tagSeparator = '; ';

/// [codes] as a table: the column names, then a row a code. Dates are ISO
/// 8601 in UTC to the millisecond, so a file read back finds its codes.
/// Without [notes] there is no note, folder or tags column; without
/// [places] no latitude or longitude; the bytes column is there only when
/// a code has bytes (base64).
CellRows codesTable(
  List<TransferCode> codes, {
  bool notes = true,
  bool places = true,
}) {
  final bool bytes = codes.any((TransferCode c) => c.bytes != null);
  final List<CodeColumn> columns = <CodeColumn>[
    for (final CodeColumn c in CodeColumn.values)
      if (switch (c) {
        CodeColumn.note || CodeColumn.folder || CodeColumn.tags => notes,
        CodeColumn.latitude || CodeColumn.longitude => places,
        CodeColumn.bytes => bytes,
        _ => true,
      })
        c,
  ];
  return <List<Object?>>[
    <Object?>[for (final CodeColumn c in columns) c.header],
    for (final TransferCode code in codes)
      <Object?>[
        for (final CodeColumn c in columns)
          switch (c) {
            CodeColumn.text => code.payload,
            CodeColumn.format => code.format,
            CodeColumn.kind => code.kind,
            CodeColumn.title => code.title,
            CodeColumn.date => code.createdAt?.toUtc().toIso8601String(),
            CodeColumn.origin => code.origin.name,
            CodeColumn.favourite => code.favourite ? 'true' : 'false',
            CodeColumn.note => code.note,
            CodeColumn.folder => code.folder,
            CodeColumn.tags => code.tags.join(_tagSeparator),
            CodeColumn.latitude => code.latitude,
            CodeColumn.longitude => code.longitude,
            CodeColumn.bytes => switch (code.bytes) {
              final Uint8List b => base64Encode(b),
              null => null,
            },
          },
      ],
  ];
}

/// The codes of a table ZXScanner wrote, or `null` when its first row is
/// not ZXScanner's columns. [csv]: the cells were guarded against formulas
/// (see `writeCsv`).
List<TransferCode>? ourCodes(List<List<String>> rows, {bool csv = false}) {
  if (rows.isEmpty) {
    return null;
  }
  final Map<String, CodeColumn> names = <String, CodeColumn>{
    for (final CodeColumn c in CodeColumn.values) c.header: c,
  };
  final List<CodeColumn?> header = <CodeColumn?>[
    for (final String cell in rows.first) names[cell.trim()],
  ];
  if (header.contains(null) ||
      !header.contains(CodeColumn.text) ||
      !header.contains(CodeColumn.format) ||
      !header.contains(CodeColumn.date)) {
    return null;
  }
  final List<TransferCode> codes = <TransferCode>[];
  for (final List<String> row in rows.skip(1)) {
    if (row.every((String cell) => cell.trim().isEmpty)) {
      continue;
    }
    String cell(CodeColumn column) {
      final int i = header.indexOf(column);
      if (i < 0 || i >= row.length) {
        return '';
      }
      return csv ? unguardCsv(row[i]) : row[i];
    }

    String? optional(CodeColumn column) {
      final String v = cell(column);
      return v.isEmpty ? null : v;
    }

    final String bytes = cell(CodeColumn.bytes);
    codes.add(
      TransferCode(
        payload: cell(CodeColumn.text),
        format: cell(CodeColumn.format).trim(),
        createdAt: DateTime.tryParse(cell(CodeColumn.date).trim())?.toUtc(),
        origin:
            CodeOrigin.values.asNameMap()[cell(CodeColumn.origin).trim()] ??
            CodeOrigin.imported,
        kind: optional(CodeColumn.kind)?.trim() ?? 'text',
        title: cell(CodeColumn.title),
        bytes: bytes.isEmpty ? null : _base64(bytes),
        favourite: _truth(cell(CodeColumn.favourite)),
        note: optional(CodeColumn.note),
        folder: optional(CodeColumn.folder),
        tags: <String>[
          for (final String t in cell(CodeColumn.tags).split(';'))
            if (t.trim().isNotEmpty) t.trim(),
        ],
        latitude: double.tryParse(cell(CodeColumn.latitude).trim()),
        longitude: double.tryParse(cell(CodeColumn.longitude).trim()),
      ),
    );
  }
  return codes;
}

Uint8List? _base64(String text) {
  try {
    return base64Decode(text.trim());
  } on FormatException {
    return null;
  }
}

bool _truth(String cell) => switch (cell.trim().toLowerCase()) {
  'true' || 'yes' || '1' || 'x' => true,
  _ => false,
};

// ---------------------------------------------------------------------------
// Tables of other scanner apps.

/// Which columns of another app's table hold what: indices from 0, `null`
/// for none.
@immutable
final class ColumnMatch {
  const ColumnMatch({
    required this.text,
    this.format,
    this.date,
    this.note,
    this.header = true,
  });

  /// From what [toJson] wrote, or `null`.
  static ColumnMatch? fromJson(Object? json) {
    if (json case {'text': final int text, 'header': final bool header}
        when json is Map<String, Object?>) {
      return ColumnMatch(
        text: text,
        format: json['format'] as int?,
        date: json['date'] as int?,
        note: json['note'] as int?,
        header: header,
      );
    }
    return null;
  }

  /// The column of the code's text.
  final int text;
  final int? format;
  final int? date;
  final int? note;

  /// Whether the first row is the column names.
  final bool header;

  ColumnMatch copyWith({
    int? text,
    ValueGetter<int?>? format,
    ValueGetter<int?>? date,
    ValueGetter<int?>? note,
    bool? header,
  }) => ColumnMatch(
    text: text ?? this.text,
    format: format == null ? this.format : format(),
    date: date == null ? this.date : date(),
    note: note == null ? this.note : note(),
    header: header ?? this.header,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'text': text,
    'format': format,
    'date': date,
    'note': note,
    'header': header,
  };

  /// Whether every column it names is within [width] columns.
  bool fits(int width) => <int?>[
    text,
    format,
    date,
    note,
  ].every((int? c) => c == null || c >= 0 && c < width);

  @override
  bool operator ==(Object other) =>
      other is ColumnMatch &&
      other.text == text &&
      other.format == format &&
      other.date == date &&
      other.note == note &&
      other.header == header;

  @override
  int get hashCode => Object.hash(text, format, date, note, header);
}

/// The number of columns of [rows]: of its widest row.
int widthOf(List<List<String>> rows) =>
    rows.fold(0, (int w, List<String> r) => r.length > w ? r.length : w);

/// A first guess at [rows]' columns, by the names in the first row; the
/// first column is the text when no name says so.
ColumnMatch guessColumns(List<List<String>> rows) {
  final List<String> names = <String>[
    for (final String n in rows.isEmpty ? const <String>[] : rows.first)
      n.trim().toLowerCase(),
  ];
  int? find(List<String> words) {
    for (final String w in words) {
      final int i = names.indexWhere((String n) => n == w);
      if (i >= 0) {
        return i;
      }
    }
    for (final String w in words) {
      final int i = names.indexWhere((String n) => n.contains(w));
      if (i >= 0) {
        return i;
      }
    }
    return null;
  }

  final int? format = find(<String>[
    'format',
    'barcode format',
    'symbology',
    'barcode type',
    'type',
  ]);
  final int? text = find(<String>[
    'text',
    'content',
    'contents',
    'data',
    'value',
    'barcode',
    'code',
    'raw',
    'result',
  ]);
  final int? date = find(<String>[
    'date',
    'time',
    'timestamp',
    'scanned',
    'created',
  ]);
  final int? note = find(<String>['note', 'notes', 'comment', 'description']);
  // A first row of names has no text that looks like a code's.
  final bool header =
      rows.length > 1 && (text != null || format != null || date != null);
  return ColumnMatch(
    text: text != null && text != format ? text : 0,
    format: format,
    date: date,
    note: note,
    header: header,
  );
}

/// What identifies tables of one app: the names in their first row.
String tableSignature(List<List<String>> rows) => rows.isEmpty
    ? ''
    : rows.first.map((String c) => c.trim().toLowerCase()).join('\u001f');

/// The codes of another app's table, by [match]. Rows without text are
/// left out, as are driver's licences, which History never keeps; a
/// one-time password keeps only who it is for, as when scanned.
List<TransferCode> otherCodes(List<List<String>> rows, ColumnMatch match) {
  final List<TransferCode> codes = <TransferCode>[];
  for (final List<String> row in match.header ? rows.skip(1) : rows) {
    String? cell(int? i) {
      if (i == null || i >= row.length) {
        return null;
      }
      final String v = row[i].trim();
      return v.isEmpty ? null : v;
    }

    final String? text = cell(match.text);
    if (text == null) {
      continue;
    }
    final String format = formatNameOf(cell(match.format), text);
    final NewCode? code = scannedCode(
      Barcode(
        format: BarcodeFormat.values.byName(format),
        text: text,
        bytes: Uint8List.fromList(utf8.encode(text)),
        position: const BarcodePosition(
          topLeft: Offset.zero,
          topRight: Offset.zero,
          bottomRight: Offset.zero,
          bottomLeft: Offset.zero,
        ),
      ),
      CodeOrigin.imported,
    );
    if (code == null) {
      continue;
    }
    codes.add(
      TransferCode(
        payload: code.payload,
        format: code.format,
        createdAt: parseDate(cell(match.date)),
        kind: code.kind,
        title: code.title,
        note: cell(match.note),
      ),
    );
  }
  return codes;
}

/// Other apps' names of formats: ZXing's, Android's.
const Map<String, String> _formatAliases = <String, String>{
  'qr': 'qrCode',
  'rss14': 'dataBar',
  'rssexpanded': 'dataBarExpanded',
  'gs1databar': 'dataBar',
  'gs1databarexpanded': 'dataBarExpanded',
  'upcean': 'eanUpc',
  'interleaved2of5': 'itf',
  'ean': 'ean13',
  'upc': 'upcA',
};

String _key(String name) =>
    name.toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '');

/// The library's name of the format another app calls [name]: `QR_CODE`,
/// "EAN-13", `code128`. Without one it knows, a guess from [text]: 13
/// digits are EAN-13, 8 EAN-8, 12 UPC-A, anything else a QR code.
String formatNameOf(String? name, String text) {
  final String key = _key(name ?? '');
  if (key.isNotEmpty) {
    for (final BarcodeFormat f in BarcodeFormat.values) {
      if (f != BarcodeFormat.unknown &&
          (_key(f.name) == key || _key(f.displayName) == key)) {
        return f.name;
      }
    }
    if (_formatAliases[key] case final String alias) {
      return alias;
    }
  }
  final String digits = text.trim();
  if (RegExp(r'^\d+$').hasMatch(digits)) {
    switch (digits.length) {
      case 13:
        return BarcodeFormat.ean13.name;
      case 8:
        return BarcodeFormat.ean8.name;
      case 12:
        return BarcodeFormat.upcA.name;
    }
  }
  return BarcodeFormat.qrCode.name;
}

/// The date and time patterns other apps write, tried in order.
const List<String> _datePatterns = <String>[
  'dd.MM.yyyy HH:mm:ss',
  'dd.MM.yyyy HH:mm',
  'dd.MM.yyyy',
  'MM/dd/yyyy HH:mm:ss',
  'MM/dd/yyyy h:mm:ss a',
  'MM/dd/yyyy h:mm a',
  'MM/dd/yyyy HH:mm',
  'MM/dd/yyyy',
  'dd/MM/yyyy HH:mm:ss',
  'dd/MM/yyyy HH:mm',
  'dd/MM/yyyy',
  'yyyy/MM/dd HH:mm:ss',
  'yyyy/MM/dd HH:mm',
  'MMM d, yyyy h:mm:ss a',
  'MMM d, yyyy h:mm a',
  'MMM d, yyyy',
];

/// The moment another app wrote as [text], in UTC: ISO 8601, a usual
/// date pattern (local time), seconds or milliseconds since 1970, or an
/// Excel day count. `null` when it is none of these.
DateTime? parseDate(String? text) {
  final String s = text?.trim() ?? '';
  if (s.isEmpty) {
    return null;
  }
  if (RegExp(r'^\d+(\.\d+)?$').hasMatch(s)) {
    final double n = double.parse(s);
    if (n >= 1e11) {
      return DateTime.fromMillisecondsSinceEpoch(n.round(), isUtc: true);
    }
    if (n >= 1e9) {
      return DateTime.fromMillisecondsSinceEpoch(
        (n * 1000).round(),
        isUtc: true,
      );
    }
    if (n >= 20000 && n < 80000) {
      // Excel counts days from 30 December 1899, in local time.
      final int days = n.floor();
      return DateTime(
        1899,
        12,
        30 + days,
        0,
        0,
        0,
        ((n - days) * Duration.millisecondsPerDay).round(),
      ).toUtc();
    }
    return null;
  }
  if (DateTime.tryParse(s) case final DateTime iso) {
    return iso.toUtc();
  }
  for (final String pattern in _datePatterns) {
    try {
      return DateFormat(pattern, 'en_US').parseStrict(s).toUtc();
    } on FormatException {
      continue;
    }
  }
  return null;
}
