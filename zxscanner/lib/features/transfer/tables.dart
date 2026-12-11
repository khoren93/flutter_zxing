import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_zxing/core.dart' show BarcodeItems;
import 'package:xml/xml.dart';

/// A table read from or written to a file: rows of cells. A written cell is
/// a [String], a [num] or `null` (empty); a read cell is always text.
typedef CellRows = List<List<Object?>>;

// ---------------------------------------------------------------------------
// CSV.

/// Starts a formula in a spreadsheet: a cell starting so gets a `'` in
/// front in CSV, so a code's text never runs as a formula.
final RegExp _formulaStart = RegExp(r"^'*[=+\-@\t\r]");
final RegExp _plainNumber = RegExp(r'^[+-]?\d+([.,]\d+)?$');

bool _guarded(String cell) =>
    _formulaStart.hasMatch(cell) && !_plainNumber.hasMatch(cell);

/// [rows] as CSV per RFC 4180: commas, cells quoted when they hold a comma,
/// a quote or a line break, lines ending with CRLF, and a byte order mark
/// first so Excel reads the text as UTF-8.
String writeCsv(CellRows rows) {
  final StringBuffer out = StringBuffer('\uFEFF');
  for (final List<Object?> row in rows) {
    out
      ..write(row.map(_csvCell).join(','))
      ..write('\r\n');
  }
  return out.toString();
}

String _csvCell(Object? value) {
  if (value == null) {
    return '';
  }
  String cell = value.toString();
  if (_guarded(cell)) {
    cell = "'$cell";
  }
  if (cell.contains(RegExp('[",\r\n]')) ||
      cell.trim() != cell && cell.isNotEmpty) {
    return '"${cell.replaceAll('"', '""')}"';
  }
  return cell;
}

/// The rows of CSV [text]: a byte order mark is skipped, the separator is
/// `,`, `;` or tab, whichever the first row has most of.
List<List<String>> readCsv(String text) =>
    BarcodeItems.csvRows(text).map((List<String> r) => r.toList()).toList();

/// [cell] as it was before [writeCsv] guarded it against formulas.
String unguardCsv(String cell) =>
    cell.startsWith("'") && _guarded(cell.substring(1))
    ? cell.substring(1)
    : cell;

// ---------------------------------------------------------------------------
// Excel.

const String _main =
    'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
const String _rel =
    'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
const String _pkg =
    'http://schemas.openxmlformats.org/package/2006/relationships';
const String _xmlHead =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n';

/// [rows] as an Excel workbook (.xlsx) of one sheet called [sheet]: the
/// first row in bold and frozen, text as text (never a formula), numbers
/// as numbers.
Uint8List writeXlsx(CellRows rows, {String sheet = 'History'}) {
  final StringBuffer data = StringBuffer();
  for (int r = 0; r < rows.length; r++) {
    data.write('<row r="${r + 1}">');
    final List<Object?> row = rows[r];
    for (int c = 0; c < row.length; c++) {
      final Object? value = row[c];
      final String ref = '${columnName(c)}${r + 1}';
      final String style = r == 0 ? ' s="1"' : '';
      if (value == null || value is String && value.isEmpty) {
        continue;
      }
      if (value is num && value.isFinite) {
        data.write('<c r="$ref"$style><v>$value</v></c>');
      } else {
        final String text = _escapeXml(_excelText(value.toString()));
        data.write(
          '<c r="$ref"$style t="inlineStr"><is><t xml:space="preserve">'
          '$text</t></is></c>',
        );
      }
    }
    data.write('</row>');
  }
  final String name = _escapeXml(sheet);
  final Map<String, String> files = <String, String>{
    '[Content_Types].xml': <String>[
      '$_xmlHead<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">',
      '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>',
      '<Default Extension="xml" ContentType="application/xml"/>',
      '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>',
      '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>',
      '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>',
      '</Types>',
    ].join(),
    '_rels/.rels': <String>[
      '$_xmlHead<Relationships xmlns="$_pkg">',
      '<Relationship Id="rId1" Type="$_rel/officeDocument" Target="xl/workbook.xml"/>',
      '</Relationships>',
    ].join(),
    'xl/workbook.xml': <String>[
      '$_xmlHead<workbook xmlns="$_main" xmlns:r="$_rel">',
      '<sheets><sheet name="$name" sheetId="1" r:id="rId1"/></sheets>',
      '</workbook>',
    ].join(),
    'xl/_rels/workbook.xml.rels': <String>[
      '$_xmlHead<Relationships xmlns="$_pkg">',
      '<Relationship Id="rId1" Type="$_rel/worksheet" Target="worksheets/sheet1.xml"/>',
      '<Relationship Id="rId2" Type="$_rel/styles" Target="styles.xml"/>',
      '</Relationships>',
    ].join(),
    'xl/styles.xml': <String>[
      '$_xmlHead<styleSheet xmlns="$_main">',
      '<fonts count="2"><font><sz val="11"/><name val="Calibri"/></font>',
      '<font><b/><sz val="11"/><name val="Calibri"/></font></fonts>',
      '<fills count="2"><fill><patternFill patternType="none"/></fill>',
      '<fill><patternFill patternType="gray125"/></fill></fills>',
      '<borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders>',
      '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>',
      '<cellXfs count="2"><xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>',
      '<xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/></cellXfs>',
      '<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>',
      '</styleSheet>',
    ].join(),
    'xl/worksheets/sheet1.xml': <String>[
      '$_xmlHead<worksheet xmlns="$_main">',
      '<sheetViews><sheetView workbookViewId="0">',
      '<pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/>',
      '</sheetView></sheetViews>',
      '<sheetData>$data</sheetData></worksheet>',
    ].join(),
  };
  final Archive archive = Archive();
  for (final MapEntry<String, String> f in files.entries) {
    archive.add(ArchiveFile.bytes(f.key, utf8.encode(f.value)));
  }
  return ZipEncoder().encodeBytes(archive);
}

/// The rows of the first sheet of the Excel workbook [bytes], every cell as
/// text: numbers as Excel keeps them (a date is a day count), `TRUE` and
/// `FALSE` for truth values. Throws [FormatException] when [bytes] is not
/// a workbook.
List<List<String>> readXlsx(Uint8List bytes) {
  final Archive zip;
  try {
    zip = ZipDecoder().decodeBytes(bytes);
  } on Object {
    throw const FormatException('Not a zip file');
  }
  String? part(String name) {
    final ArchiveFile? file = zip.find(name);
    return file == null
        ? null
        : utf8.decode(file.content, allowMalformed: true);
  }

  final String sheet = _firstSheet(part) ?? 'xl/worksheets/sheet1.xml';
  final String? xml = part(sheet);
  if (xml == null) {
    throw const FormatException('No sheet in the workbook');
  }
  final List<String> shared = <String>[
    if (part('xl/sharedStrings.xml') case final String s)
      for (final XmlElement si in XmlDocument.parse(
        s,
      ).findAllElements('si', namespaceUri: '*'))
        _excelUntext(_runs(si)),
  ];
  final List<List<String>> rows = <List<String>>[];
  for (final XmlElement row in XmlDocument.parse(
    xml,
  ).findAllElements('row', namespaceUri: '*')) {
    final int? r = int.tryParse(row.getAttribute('r') ?? '');
    if (r != null) {
      while (rows.length < r - 1) {
        rows.add(<String>[]);
      }
    }
    final List<String> cells = <String>[];
    for (final XmlElement c in row.findElements('c', namespaceUri: '*')) {
      final int? at = _columnOf(c.getAttribute('r'));
      if (at != null) {
        while (cells.length < at) {
          cells.add('');
        }
      }
      final String? v = c.getElement('v', namespaceUri: '*')?.innerText;
      cells.add(switch (c.getAttribute('t')) {
        'inlineStr' => _excelUntext(
          _runs(c.getElement('is', namespaceUri: '*') ?? c),
        ),
        's' => switch (int.tryParse(v ?? '')) {
          final int i when i >= 0 && i < shared.length => shared[i],
          _ => '',
        },
        'b' => v == '1' ? 'TRUE' : 'FALSE',
        'e' => '',
        _ => _excelUntext(v ?? ''),
      });
    }
    rows.add(cells);
  }
  return rows;
}

/// The path of the first sheet, by the workbook and its relationships.
String? _firstSheet(String? Function(String name) part) {
  final String? workbook = part('xl/workbook.xml');
  final String? rels = part('xl/_rels/workbook.xml.rels');
  if (workbook == null || rels == null) {
    return null;
  }
  final XmlElement? first = XmlDocument.parse(workbook)
      .findAllElements('sheet', namespaceUri: '*')
      .firstOrNull;
  final String? id = first?.attributes
      .where((XmlAttribute a) => a.name.local == 'id')
      .firstOrNull
      ?.value;
  if (id == null) {
    return null;
  }
  for (final XmlElement r in XmlDocument.parse(
    rels,
  ).findAllElements('Relationship', namespaceUri: '*')) {
    if (r.getAttribute('Id') == id) {
      final String target = r.getAttribute('Target') ?? '';
      return target.startsWith('/') ? target.substring(1) : 'xl/$target';
    }
  }
  return null;
}

/// The text of a string item: its runs together, phonetic hints left out.
String _runs(XmlElement e) => <String>[
  for (final XmlElement t in e.findAllElements('t', namespaceUri: '*'))
    if (t.parentElement?.name.local != 'rPh') t.innerText,
].join();

/// The column letters of a cell reference ("AB12") as an index from 0.
int? _columnOf(String? ref) {
  if (ref == null) {
    return null;
  }
  int n = 0;
  int letters = 0;
  for (final int unit in ref.codeUnits) {
    if (unit >= 65 && unit <= 90) {
      n = n * 26 + unit - 64;
      letters++;
    } else {
      break;
    }
  }
  return letters == 0 ? null : n - 1;
}

/// The letters of column [index] (from 0): A, B, … Z, AA.
String columnName(int index) {
  String name = '';
  int n = index + 1;
  while (n > 0) {
    final int r = (n - 1) % 26;
    name = String.fromCharCode(65 + r) + name;
    n = (n - 1) ~/ 26;
  }
  return name;
}

final RegExp _escaped = RegExp('_x[0-9A-Fa-f]{4}_');

/// [text] as Excel keeps it: control characters, which XML cannot hold,
/// as `_xHHHH_`, and a `_x` that looks like one escaped itself.
String _excelText(String text) {
  final StringBuffer out = StringBuffer();
  for (int i = 0; i < text.length; i++) {
    final int unit = text.codeUnitAt(i);
    if (unit == 0x5F && _escaped.matchAsPrefix(text, i) != null) {
      out.write('_x005F_');
    } else if (unit < 0x20 && unit != 0x09 && unit != 0x0A && unit != 0x0D ||
        unit == 0xFFFE ||
        unit == 0xFFFF) {
      out.write('_x${unit.toRadixString(16).toUpperCase().padLeft(4, '0')}_');
    } else {
      out.writeCharCode(unit);
    }
  }
  return out.toString();
}

/// The reverse of [_excelText].
String _excelUntext(String text) => text.replaceAllMapped(
  _escaped,
  (Match m) => String.fromCharCode(int.parse(m[0]!.substring(2, 6), radix: 16)),
);

String _escapeXml(String text) => text
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll('\r', '&#13;');
