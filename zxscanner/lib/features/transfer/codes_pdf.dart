import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart' show ZLibEncoder;
import 'package:flutter_zxing/rendering.dart';
import 'package:intl/intl.dart';

import '../../data/transfer.dart';
import '../../platform/code_maker.dart';
import '../history/history_state.dart' show formatLabel, formatOf;

// A4 in points.
const double _pageWidth = 595.28;
const double _pageHeight = 841.89;
const double _margin = 40;
const double _rowHeight = 96;
const double _codeBox = 80;
const double _linearWidth = 120;
const double _linearHeight = 56;
const double _textLeft = _margin + _linearWidth + 18;
const double _top = _pageHeight - _margin - 24;
const int _rowsPerPage = 7;
const double _textWidth = _pageWidth - _margin - _textLeft;

/// [codes] as a list to print on A4: each code drawn as vectors by the
/// library's encoder, with its title, text, format, date and, with
/// [notes], its note, folder and tags.
///
/// The PDF's built-in fonts hold Windows-1252 only (Western European
/// letters): a line with other letters is written in [font], the
/// downloaded PDF font, embedded with the letters the file uses; without
/// it those letters print as `?` (see [codesPdfTexts]). A code the
/// encoder cannot draw (a format it only reads, a one-time password kept
/// without its secret) gets an empty box.
Future<Uint8List> codesPdf(
  List<TransferCode> codes,
  CodeMaker maker, {
  required DateTime now,
  bool notes = true,
  PdfFont? font,
}) async {
  final _Pdf pdf = _Pdf(font);
  final int pages = codes.isEmpty ? 1 : (codes.length / _rowsPerPage).ceil();
  final DateFormat when = DateFormat('yyyy-MM-dd HH:mm', 'en_US');
  for (int p = 0; p < pages; p++) {
    final StringBuffer page = StringBuffer();
    // The head: the app, how many codes, the day; the page number below.
    pdf.text(page, 'F2', 13, _margin, _pageHeight - _margin, 'ZXScanner');
    pdf.text(
      page,
      'F1',
      9,
      _pageWidth - _margin - 160,
      _pageHeight - _margin,
      '${codes.length} · ${DateFormat('yyyy-MM-dd', 'en_US').format(now.toLocal())}',
      grey: true,
    );
    pdf.text(
      page,
      'F1',
      8,
      _margin,
      _margin - 16,
      '${p + 1} / $pages',
      grey: true,
    );
    final int first = p * _rowsPerPage;
    final int last = first + _rowsPerPage > codes.length
        ? codes.length
        : first + _rowsPerPage;
    for (int i = first; i < last; i++) {
      final TransferCode code = codes[i];
      final double y = _top - (i - first) * _rowHeight;
      page.write(
        '0.85 G 0.5 w $_margin ${y - _rowHeight + 6} m '
        '${_pageWidth - _margin} ${y - _rowHeight + 6} l S\n',
      );
      await _symbol(page, code, maker, y - 8);
      double line = y - 18;
      if (code.title.isNotEmpty && code.title != code.payload) {
        pdf.text(
          page,
          'F2',
          11,
          _textLeft,
          line,
          _fit(code.title, _textWidth, 11, 0.56),
        );
        line -= 14;
      }
      for (final String l in _wrap(code.payload, _textWidth, 9, 3)) {
        pdf.text(page, 'F3', 9, _textLeft, line, l);
        line -= 11;
      }
      final List<String> meta = <String>[
        formatLabel(code.format),
        if (code.createdAt case final DateTime at) when.format(at.toLocal()),
        if (notes) ?code.folder,
        if (notes) ...code.tags.map((String t) => '#$t'),
      ];
      pdf.text(
        page,
        'F1',
        8.5,
        _textLeft,
        line - 2,
        _fit(meta.join(' · '), _textWidth, 8.5, 0.5),
        grey: true,
      );
      line -= 14;
      if (notes && (code.note?.trim().isNotEmpty ?? false)) {
        pdf.text(
          page,
          'F4',
          9,
          _textLeft,
          line - 2,
          _fit(
            code.note!.trim().replaceAll(RegExp(r'\s+'), ' '),
            _textWidth,
            9,
            0.5,
          ),
        );
      }
    }
    pdf.page(page.toString());
  }
  return pdf.close();
}

/// Draws [code] with its top at [top]: a square for 2D codes, a strip for
/// barcodes; an outline when it cannot be drawn.
Future<void> _symbol(
  StringBuffer out,
  TransferCode code,
  CodeMaker maker,
  double top,
) async {
  final BarcodeFormat? format = formatOf(code.format);
  final bool linear = format?.isLinear ?? false;
  BarcodeSymbol? symbol;
  if (format != null &&
      format != BarcodeFormat.unknown &&
      (code.payload.isNotEmpty || code.bytes != null)) {
    try {
      symbol = await maker.encode(
        CodeSpec(
          format: format,
          payload: code.bytes == null ? code.payload : null,
          bytes: code.bytes,
        ),
        BarcodeStyle.classic,
      );
    } on Object {
      symbol = null;
    }
  }
  final double boxW = linear ? _linearWidth : _codeBox;
  final double boxH = linear ? _linearHeight : _codeBox;
  final double left = _margin + (linear ? 0 : (_linearWidth - _codeBox) / 2);
  if (symbol == null || symbol.width == 0 || symbol.height == 0) {
    out.write('0.8 G 0.5 w $left ${top - boxH} $boxW $boxH re S\n');
    return;
  }
  final double sx;
  final double sy;
  if (linear) {
    sx = boxW / symbol.width;
    sy = boxH / symbol.height;
  } else {
    final double s =
        boxW / (symbol.width > symbol.height ? symbol.width : symbol.height);
    sx = s;
    sy = s;
  }
  out.write('0 g\n');
  for (int y = 0; y < symbol.height; y++) {
    int x = 0;
    while (x < symbol.width) {
      if (symbol.modules[y * symbol.width + x] == 0) {
        x++;
        continue;
      }
      final int start = x;
      while (x < symbol.width && symbol.modules[y * symbol.width + x] != 0) {
        x++;
      }
      out.write(
        '${_n(left + start * sx)} ${_n(top - (y + 1) * sy)} '
        '${_n((x - start) * sx)} ${_n(sy)} re\n',
      );
    }
  }
  out.write('f\n');
}

String _n(double v) => v.toStringAsFixed(2);

/// The texts [codesPdf] writes for [codes], to tell beforehand whether
/// they need the PDF font: titles, texts, folders, tags and, with
/// [notes], notes.
List<String> codesPdfTexts(List<TransferCode> codes, {bool notes = true}) =>
    <String>[
      for (final TransferCode c in codes) ...<String>[
        c.title,
        c.payload,
        if (notes) ...<String>[?c.folder, ...c.tags, ?c.note],
      ],
    ];

/// Whether the PDF's built-in fonts show [rune]: Windows-1252, controls
/// as spaces.
bool codesPdfShows(int rune) =>
    rune < 0x7F || (rune >= 0xA0 && rune <= 0xFF) || _winAnsi.containsKey(rune);

/// [text] cut with "…" to about [width] points of a font whose letters are
/// [em] of [size] wide on average.
String _fit(String text, double width, double size, double em) {
  final String line = text.replaceAll(RegExp(r'[\r\n]+'), ' ');
  final int max = (width / (size * em)).floor();
  return line.length <= max ? line : '${line.substring(0, max - 1)}…';
}

/// [text] in lines of the monospace font, at most [lines] of them.
List<String> _wrap(String text, double width, double size, int lines) {
  final int max = (width / (size * 0.6)).floor();
  final List<String> out = <String>[];
  for (final String para in text.split(RegExp(r'\r\n|\r|\n'))) {
    String rest = para;
    do {
      if (out.length == lines) {
        final String end = out[lines - 1];
        out[lines - 1] = end.isEmpty
            ? '…'
            : '${end.substring(0, end.length - 1)}…';
        return out;
      }
      final int cut = rest.length > max ? max : rest.length;
      out.add(rest.substring(0, cut));
      rest = rest.substring(cut);
    } while (rest.isNotEmpty);
  }
  return out;
}

/// The Windows-1252 letters outside Latin-1, by their bytes.
const Map<int, int> _winAnsi = <int, int>{
  0x20AC: 0x80,
  0x201A: 0x82,
  0x201E: 0x84,
  0x2026: 0x85,
  0x2020: 0x86,
  0x2021: 0x87,
  0x2030: 0x89,
  0x2039: 0x8B,
  0x2018: 0x91,
  0x2019: 0x92,
  0x201C: 0x93,
  0x201D: 0x94,
  0x2022: 0x95,
  0x2013: 0x96,
  0x2014: 0x97,
  0x2122: 0x99,
  0x203A: 0x9B,
  0x00B7: 0xB7,
};

/// [text] as a PDF string in WinAnsi: `?` for what the fonts lack.
String _escape(String text) {
  final StringBuffer out = StringBuffer();
  for (final int rune in text.runes) {
    final int byte = switch (rune) {
      < 0x20 => 0x20,
      < 0x7F => rune,
      >= 0xA0 && <= 0xFF => rune,
      _ => _winAnsi[rune] ?? 0x3F,
    };
    if (byte == 0x28 || byte == 0x29 || byte == 0x5C) {
      out.write(r'\');
    }
    out.writeCharCode(byte);
  }
  return out.toString();
}

/// A small PDF writer: pages of drawing operators with four built-in fonts,
/// and [font] as `/F5` for the lines they cannot show.
class _Pdf {
  _Pdf(this.font);

  final PdfFont? font;

  final List<String> _pages = <String>[];

  /// The lines written in [font].
  final List<String> _embedded = <String>[];

  void page(String content) => _pages.add(content);

  /// [text] at [x], [y] in [font] (`F1` to `F4`), or in the embedded
  /// font when it has letters [font] lacks: bold drawn with a thin
  /// outline, oblique slanted.
  void text(
    StringBuffer out,
    String font,
    double size,
    double x,
    double y,
    String text, {
    bool grey = false,
  }) {
    final String ink = grey ? '0.4' : '0';
    final PdfFont? embedded = this.font;
    if (embedded == null || text.runes.every(codesPdfShows)) {
      out.write(
        'BT $ink g /$font ${_n(size)} Tf '
        '${_n(x)} ${_n(y)} Td (${_escape(text)}) Tj ET\n',
      );
      return;
    }
    final String line = text.replaceAll(RegExp('[\x00-\x1F]'), ' ');
    _embedded.add(line);
    final String style = switch (font) {
      'F2' => '$ink G 2 Tr ${_n(size * 0.03)} w ',
      _ => '',
    };
    final String at = font == 'F4'
        ? '1 0 0.2 1 ${_n(x)} ${_n(y)} Tm'
        : '${_n(x)} ${_n(y)} Td';
    // Inside q … Q: the outline's mode and width end with the line.
    out.write(
      'q BT $ink g $style/F5 ${_n(size)} Tf $at '
      '${embedded.pdfText(line)} Tj ET Q\n',
    );
  }

  Uint8List close() {
    final BytesBuilder out = BytesBuilder(copy: false);
    final List<int> offsets = <int>[];
    void object(int n, List<int> body) {
      offsets.add(out.length);
      out
        ..add(latin1.encode('$n 0 obj\n'))
        ..add(body)
        ..add(latin1.encode('\nendobj\n'));
    }

    out.add(latin1.encode('%PDF-1.4\n%âãÏÓ\n'));
    // 1 catalog, 2 pages, 3–6 fonts, then a page and its content each,
    // then the embedded font.
    const int firstPage = 7;
    final PdfFont? font = _embedded.isEmpty ? null : this.font;
    final int fontObject = firstPage + _pages.length * 2;
    final List<int> kids = <int>[
      for (int i = 0; i < _pages.length; i++) firstPage + i * 2,
    ];
    object(1, latin1.encode('<< /Type /Catalog /Pages 2 0 R >>'));
    object(
      2,
      latin1.encode(
        '<< /Type /Pages /Kids [${kids.map((int k) => '$k 0 R').join(' ')}] '
        '/Count ${_pages.length} >>',
      ),
    );
    const List<String> fonts = <String>[
      'Helvetica',
      'Helvetica-Bold',
      'Courier',
      'Helvetica-Oblique',
    ];
    for (int i = 0; i < fonts.length; i++) {
      object(
        3 + i,
        latin1.encode(
          '<< /Type /Font /Subtype /Type1 /BaseFont /${fonts[i]} '
          '/Encoding /WinAnsiEncoding >>',
        ),
      );
    }
    for (int i = 0; i < _pages.length; i++) {
      final int n = firstPage + i * 2;
      object(
        n,
        latin1.encode(
          '<< /Type /Page /Parent 2 0 R '
          '/MediaBox [0 0 $_pageWidth $_pageHeight] '
          '/Resources << /Font << /F1 3 0 R /F2 4 0 R /F3 5 0 R /F4 6 0 R '
          '${font == null ? '' : '/F5 $fontObject 0 R '}>> >> '
          '/Contents ${n + 1} 0 R >>',
        ),
      );
      final Uint8List data = const ZLibEncoder().encodeBytes(
        latin1.encode(_pages[i]),
      );
      object(n + 1, <int>[
        ...latin1.encode(
          '<< /Length ${data.length} /Filter /FlateDecode >>\nstream\n',
        ),
        ...data,
        ...latin1.encode('\nendstream'),
      ]);
    }
    if (font != null) {
      final Map<int, Uint8List> objects = font.pdfObjects(
        _embedded,
        font: fontObject,
        next: fontObject + 1,
      );
      for (int n = fontObject; n < fontObject + objects.length; n++) {
        object(n, objects[n]!);
      }
    }
    final int xref = out.length;
    final StringBuffer table = StringBuffer(
      'xref\n0 ${offsets.length + 1}\n0000000000 65535 f \n',
    );
    for (final int o in offsets) {
      table.write('${o.toString().padLeft(10, '0')} 00000 n \n');
    }
    table.write(
      'trailer\n<< /Size ${offsets.length + 1} /Root 1 0 R >>\n'
      'startxref\n$xref\n%%EOF\n',
    );
    out.add(latin1.encode(table.toString()));
    return out.takeBytes();
  }
}
