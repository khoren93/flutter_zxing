// A TrueType font embedded in the label sheet PDF for text its built-in
// Courier cannot show: read in Dart (cmap, hmtx, head, hhea, maxp, OS/2,
// post, name, loca, glyf), cut down to the glyphs a document uses and
// written as a Type0 font with Identity-H encoding and a ToUnicode map.
import 'dart:convert' show latin1;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import 'label_sheet.dart';
import 'pdf_deflate.dart' if (dart.library.io) 'pdf_deflate_io.dart';

/// A TrueType font for the text of a PDF: Cyrillic, Armenian, Greek or any
/// other script the PDF's built-in fonts do not have.
///
/// [BarcodeLabelSheet.pdf] writes its captions in Courier, which holds
/// Latin-1 only; pass a font to `pdf(font:)` and the captions are written
/// in it instead, embedded in the file with just the glyphs the captions
/// use (a few kilobytes), so the text can be copied and searched too:
///
/// ```dart
/// final PdfFont font = PdfFont(await File('NotoSans.ttf').readAsBytes());
/// final Uint8List pdf = await sheet.pdf(items, font: font);
/// ```
///
/// A TrueType font (`glyf` outlines, `.ttf`) is needed: an OpenType font
/// with CFF outlines (`.otf`) is refused. A character the font has no
/// glyph for prints as `?`. Letters are drawn one after another, without
/// kerning, ligatures or the shaping of scripts such as Arabic or
/// Devanagari.
///
/// For a PDF writer of your own, [pdfText] writes a string for `Tj` and
/// [pdfObjects] the objects that embed the font.
@immutable
final class PdfFont {
  /// Reads the TrueType font [trueType] (the bytes of a `.ttf` file).
  ///
  /// Throws [FormatException] if it is not a TrueType font or a table it
  /// needs is missing or broken, and [ArgumentError] if its licence bits
  /// (`OS/2` `fsType`) do not allow embedding it in a document.
  factory PdfFont(Uint8List trueType) {
    try {
      return _read(trueType);
    } on RangeError {
      throw const FormatException('The TrueType font is cut short');
    }
  }

  const PdfFont._({
    required Uint8List bytes,
    required Map<String, (int, int)> tables,
    required this.name,
    required Map<int, int> glyphs,
    required Uint16List advances,
    required int unitsPerEm,
    required int numGlyphs,
    required bool longLoca,
    required bool subsettable,
    required List<int> box,
    required int ascent,
    required int descent,
    required int capHeight,
    required double italicAngle,
    required int weight,
    required bool fixedPitch,
  }) : _bytes = bytes,
       _tables = tables,
       _glyphs = glyphs,
       _advances = advances,
       _unitsPerEm = unitsPerEm,
       _numGlyphs = numGlyphs,
       _longLoca = longLoca,
       _subsettable = subsettable,
       _box = box,
       _ascent = ascent,
       _descent = descent,
       _capHeight = capHeight,
       _italicAngle = italicAngle,
       _weight = weight,
       _fixedPitch = fixedPitch;

  /// The font's PostScript name (`name` table, name 6), such as
  /// `NotoSans-Regular`; `Embedded` for a font without one.
  final String name;

  final Uint8List _bytes;

  /// Offset and length of each table, by tag.
  final Map<String, (int, int)> _tables;

  /// The glyph of each character the font has.
  final Map<int, int> _glyphs;

  /// The advance width of each glyph, in font units.
  final Uint16List _advances;
  final int _unitsPerEm;
  final int _numGlyphs;
  final bool _longLoca;

  /// Whether the licence bits allow embedding only some glyphs.
  final bool _subsettable;

  /// xMin, yMin, xMax, yMax in font units.
  final List<int> _box;
  final int _ascent;
  final int _descent;
  final int _capHeight;
  final double _italicAngle;
  final int _weight;
  final bool _fixedPitch;

  /// Whether the built-in fonts of the package's PDFs show every character
  /// of [text]: printable Latin-1, English and Western European letters.
  /// [BarcodeLabelSheet.pdf] prints any other character as `?` unless it
  /// is given a [PdfFont].
  static bool builtInCanShow(String text) {
    for (final int r in text.runes) {
      if (!((r >= 0x20 && r < 0x7F) || (r >= 0xA0 && r <= 0xFF))) {
        return false;
      }
    }
    return true;
  }

  /// Whether the font has a glyph for every character of [text].
  bool canShow(String text) {
    for (final int r in text.runes) {
      if (!_glyphs.containsKey(r)) {
        return false;
      }
    }
    return true;
  }

  /// The width of [text] at font size [size], in the unit of [size].
  double widthOf(String text, double size) {
    int units = 0;
    for (final int r in text.runes) {
      units += _advances[_glyphOf(r)];
    }
    return units * size / _unitsPerEm;
  }

  /// The glyph [rune] prints as: its own, else `?`, else the font's
  /// missing glyph (0).
  int _glyphOf(int rune) => _glyphs[rune] ?? _glyphs[0x3F] ?? 0;

  /// [text] as a PDF hex string of glyph ids (`<0024002F>`), for `Tj` with
  /// this font selected by `Tf`: the font is embedded with Identity-H
  /// encoding, two bytes a glyph. A character the font lacks is its `?`.
  String pdfText(String text) {
    final StringBuffer s = StringBuffer('<');
    for (final int r in text.runes) {
      s.write(_glyphOf(r).toRadixString(16).toUpperCase().padLeft(4, '0'));
    }
    s.write('>');
    return s.toString();
  }

  /// The PDF objects that embed the font for [texts] (everything the
  /// document shows in it with [pdfText]), by object number: the Type0
  /// font dictionary as object [font], for a page's `/Font` resources, and
  /// its descendant font, font descriptor, font file and ToUnicode map as
  /// objects [next], [next] + 1, [next] + 2 and [next] + 3.
  ///
  /// Each value is what goes between `n 0 obj` and `endobj`: a dictionary,
  /// or a dictionary and its stream (compressed where zlib is available).
  /// The font file holds the glyphs of [texts] only, unless the font's
  /// licence bits forbid subsetting.
  Map<int, Uint8List> pdfObjects(
    Iterable<String> texts, {
    required int font,
    required int next,
  }) {
    // The text each glyph stands for: its first character.
    final Map<int, int> unicode = <int, int>{};
    for (final String t in texts) {
      for (final int r in t.runes) {
        unicode.putIfAbsent(
          _glyphOf(r),
          () => _glyphs.containsKey(r) ? r : 0x3F,
        );
      }
    }
    final List<int> used = <int>{0, ...unicode.keys}.toList()..sort();
    final String base = '${_tag(used)}+$name';
    final double k = 1000 / _unitsPerEm;
    int scaled(int v) => (v * k).round();

    final StringBuffer widths = StringBuffer();
    for (int i = 0; i < used.length;) {
      int j = i;
      while (j + 1 < used.length && used[j + 1] == used[j] + 1) {
        j++;
      }
      widths.write('${used[i]}[');
      for (int g = i; g <= j; g++) {
        widths.write('${g > i ? ' ' : ''}${scaled(_advances[used[g]])}');
      }
      widths.write(']');
      i = j + 1;
    }
    final int flags = 32 | (_fixedPitch ? 1 : 0) | (_italicAngle != 0 ? 64 : 0);
    final double stem = (_weight - 50) / 900;
    final Uint8List file = _subsettable ? _subset(used) : _bytes;

    Uint8List dict(String body) => latin1.encode(body);
    return <int, Uint8List>{
      font: dict(
        '<</Type/Font/Subtype/Type0/BaseFont/$base/Encoding/Identity-H'
        '/DescendantFonts[$next 0 R]/ToUnicode ${next + 3} 0 R>>',
      ),
      next: dict(
        '<</Type/Font/Subtype/CIDFontType2'
        '/BaseFont/$base/CIDSystemInfo$_identity'
        '/FontDescriptor ${next + 1} 0 R/DW ${scaled(_advances[0])}'
        '/W[$widths]/CIDToGIDMap/Identity>>',
      ),
      next + 1: dict(
        '<</Type/FontDescriptor/FontName/$base/Flags $flags'
        '/FontBBox[${_box.map(scaled).join(' ')}]'
        '/ItalicAngle ${_italicAngle.toStringAsFixed(2)}'
        '/Ascent ${scaled(_ascent)}/Descent ${scaled(_descent)}'
        '/CapHeight ${scaled(_capHeight)}'
        '/StemV ${(10 + 220 * stem * stem).round()}'
        '/FontFile2 ${next + 2} 0 R>>',
      ),
      next + 2: _stream('/Length1 ${file.length}', file),
      next + 3: _stream('', latin1.encode(_toUnicode(unicode))),
    };
  }

  /// The character collection of a font with Identity-H encoding.
  static const String _identity =
      '<</Registry(Adobe)/Ordering(Identity)/Supplement 0>>';

  /// A stream object's body: [dict] entries, its length and filter, then
  /// [data].
  static Uint8List _stream(String dict, Uint8List raw) {
    final Uint8List? packed = deflate(raw);
    final Uint8List data = packed ?? raw;
    final BytesBuilder b = BytesBuilder(copy: false)
      ..add(
        latin1.encode(
          '<<$dict/Length ${data.length}'
          '${packed == null ? '' : '/Filter/FlateDecode'}>>\nstream\n',
        ),
      )
      ..add(data)
      ..add(latin1.encode('\nendstream'));
    return b.takeBytes();
  }

  /// The ToUnicode CMap of [unicode] (glyph to character): what copying
  /// and searching the text find.
  static String _toUnicode(Map<int, int> unicode) {
    final List<int> glyphs = unicode.keys.toList()..sort();
    final StringBuffer s = StringBuffer(
      '/CIDInit/ProcSet findresource begin\n'
      '12 dict begin\n'
      'begincmap\n'
      '/CIDSystemInfo<</Registry(Adobe)/Ordering(UCS)/Supplement 0>>def\n'
      '/CMapName/Adobe-Identity-UCS def\n'
      '/CMapType 2 def\n'
      '1 begincodespacerange\n<0000><FFFF>\nendcodespacerange\n',
    );
    String hex(int v) => v.toRadixString(16).toUpperCase().padLeft(4, '0');
    // At most 100 entries a block.
    for (int i = 0; i < glyphs.length; i += 100) {
      final int end = i + 100 < glyphs.length ? i + 100 : glyphs.length;
      s.write('${end - i} beginbfchar\n');
      for (int j = i; j < end; j++) {
        final String text = String.fromCharCode(unicode[glyphs[j]]!);
        s.write('<${hex(glyphs[j])}><');
        for (final int unit in text.codeUnits) {
          s.write(hex(unit));
        }
        s.write('>\n');
      }
      s.write('endbfchar\n');
    }
    s.write(
      'endcmap\n'
      'CMapName currentdict/CMap defineresource pop\n'
      'end\nend\n',
    );
    return s.toString();
  }

  /// The six capital letters before a subset font's name, from its
  /// glyphs: a different subset, a different name.
  static String _tag(List<int> glyphs) {
    int h = 0x811C9DC5;
    for (final int g in glyphs) {
      h = ((h ^ g) * 0x01000193) & 0xFFFFFFFF;
    }
    final StringBuffer s = StringBuffer();
    for (int i = 0; i < 6; i++) {
      s.writeCharCode(0x41 + h % 26);
      h ~/= 26;
    }
    return s.toString();
  }

  /// The font with only the outlines of [used] (and the glyphs they are
  /// made of): every glyph keeps its number, the others are empty. Keeps
  /// the tables a PDF reader needs and drops the rest (layout, variations,
  /// bitmaps).
  Uint8List _subset(List<int> used) {
    final ByteData d = ByteData.sublistView(_bytes);
    final (int glyf, int glyfLength) = _tables['glyf']!;
    final (int loca, _) = _tables['loca']!;
    int locaAt(int g) =>
        _longLoca ? d.getUint32(loca + g * 4) : d.getUint16(loca + g * 2) * 2;

    // The glyphs, with those composite glyphs are made of.
    final Set<int> keep = <int>{};
    final List<int> todo = <int>[...used];
    while (todo.isNotEmpty) {
      final int g = todo.removeLast();
      if (g >= _numGlyphs || !keep.add(g)) {
        continue;
      }
      final int start = locaAt(g);
      final int end = locaAt(g + 1);
      if (end - start < 10 || end > glyfLength) {
        continue;
      }
      if (d.getInt16(glyf + start) >= 0) {
        continue;
      }
      // A composite glyph: its components.
      int at = glyf + start + 10;
      while (at + 4 <= glyf + end) {
        final int flags = d.getUint16(at);
        todo.add(d.getUint16(at + 2));
        at += 4 + ((flags & 0x0001) != 0 ? 4 : 2);
        if ((flags & 0x0008) != 0) {
          at += 2;
        } else if ((flags & 0x0040) != 0) {
          at += 4;
        } else if ((flags & 0x0080) != 0) {
          at += 8;
        }
        if ((flags & 0x0020) == 0) {
          break;
        }
      }
    }

    final BytesBuilder glyphs = BytesBuilder(copy: false);
    final ByteData newLoca = ByteData((_numGlyphs + 1) * 4);
    for (int g = 0; g < _numGlyphs; g++) {
      newLoca.setUint32(g * 4, glyphs.length);
      if (!keep.contains(g)) {
        continue;
      }
      final int start = locaAt(g);
      final int end = locaAt(g + 1);
      if (end > start && end <= glyfLength) {
        glyphs.add(Uint8List.sublistView(_bytes, glyf + start, glyf + end));
        while (glyphs.length % 4 != 0) {
          glyphs.addByte(0);
        }
      }
    }
    newLoca.setUint32(_numGlyphs * 4, glyphs.length);

    Uint8List table(String tag) {
      final (int offset, int length) = _tables[tag]!;
      return Uint8List.fromList(
        Uint8List.sublistView(_bytes, offset, offset + length),
      );
    }

    final Uint8List head = table('head');
    ByteData.sublistView(head)
      ..setUint32(8, 0) // checkSumAdjustment, set below
      ..setInt16(50, 1); // long offsets in loca
    final Map<String, Uint8List> out = <String, Uint8List>{
      'head': head,
      'hhea': table('hhea'),
      'maxp': table('maxp'),
      'hmtx': table('hmtx'),
      'loca': newLoca.buffer.asUint8List(),
      'glyf': glyphs.takeBytes(),
      for (final String tag in const <String>[
        'cmap',
        'cvt ',
        'fpgm',
        'prep',
        'OS/2',
        'name',
      ])
        if (_tables.containsKey(tag)) tag: table(tag),
    };
    if (_tables.containsKey('post') && _tables['post']!.$2 >= 32) {
      // Version 3: the glyph names left out.
      final Uint8List post = Uint8List.fromList(table('post').sublist(0, 32));
      ByteData.sublistView(post).setUint32(0, 0x00030000);
      out['post'] = post;
    }
    return _sfnt(out);
  }

  /// [tables] as a TrueType file, its checksums set.
  static Uint8List _sfnt(Map<String, Uint8List> tables) {
    final List<String> tags = tables.keys.toList()..sort();
    final int n = tags.length;
    int power = 1;
    int log = 0;
    while (power * 2 <= n) {
      power *= 2;
      log++;
    }
    final int headerSize = 12 + 16 * n;
    int size = headerSize;
    for (final String t in tags) {
      size += (tables[t]!.length + 3) & ~3;
    }
    final Uint8List bytes = Uint8List(size);
    final ByteData d = ByteData.sublistView(bytes)
      ..setUint32(0, 0x00010000)
      ..setUint16(4, n)
      ..setUint16(6, power * 16)
      ..setUint16(8, log)
      ..setUint16(10, n * 16 - power * 16);
    int at = headerSize;
    int? headAt;
    for (int i = 0; i < n; i++) {
      final String tag = tags[i];
      final Uint8List data = tables[tag]!;
      bytes.setRange(at, at + data.length, data);
      final int record = 12 + 16 * i;
      for (int c = 0; c < 4; c++) {
        d.setUint8(record + c, tag.codeUnitAt(c));
      }
      d
        ..setUint32(record + 4, _checksum(bytes, at, data.length))
        ..setUint32(record + 8, at)
        ..setUint32(record + 12, data.length);
      if (tag == 'head') {
        headAt = at;
      }
      at += (data.length + 3) & ~3;
    }
    if (headAt != null) {
      d.setUint32(
        headAt + 8,
        (0xB1B0AFBA - _checksum(bytes, 0, size)) & 0xFFFFFFFF,
      );
    }
    return bytes;
  }

  /// The TrueType checksum of [length] bytes from [offset]: their sum as
  /// big-endian 32-bit numbers, zero-padded.
  static int _checksum(Uint8List bytes, int offset, int length) {
    int sum = 0;
    for (int i = 0; i < length; i += 4) {
      int word = 0;
      for (int b = 0; b < 4; b++) {
        word = (word << 8) | (i + b < length ? bytes[offset + i + b] : 0);
      }
      sum = (sum + word) & 0xFFFFFFFF;
    }
    return sum;
  }

  static PdfFont _read(Uint8List bytes) {
    final ByteData d = ByteData.sublistView(bytes);
    final int version = d.getUint32(0);
    if (version == 0x4F54544F) {
      throw const FormatException(
        'An OpenType font with CFF outlines (OTTO): a TrueType font is needed',
      );
    }
    if (version != 0x00010000 && version != 0x74727565) {
      throw const FormatException('Not a TrueType font');
    }
    final Map<String, (int, int)> tables = <String, (int, int)>{};
    final int count = d.getUint16(4);
    for (int i = 0; i < count; i++) {
      final int record = 12 + 16 * i;
      final String tag = String.fromCharCodes(
        bytes.sublist(record, record + 4),
      );
      final int offset = d.getUint32(record + 8);
      final int length = d.getUint32(record + 12);
      if (offset + length > bytes.length) {
        throw FormatException('The table $tag is cut short');
      }
      tables[tag] = (offset, length);
    }
    for (final String tag in const <String>[
      'cmap',
      'glyf',
      'head',
      'hhea',
      'hmtx',
      'loca',
      'maxp',
    ]) {
      if (!tables.containsKey(tag)) {
        throw FormatException('The font has no $tag table');
      }
    }
    int at(String tag) => tables[tag]!.$1;

    final int head = at('head');
    final int unitsPerEm = d.getUint16(head + 18);
    if (unitsPerEm == 0) {
      throw const FormatException('The font has no units per em');
    }
    final List<int> box = <int>[
      d.getInt16(head + 36),
      d.getInt16(head + 38),
      d.getInt16(head + 40),
      d.getInt16(head + 42),
    ];
    final bool longLoca = d.getInt16(head + 50) == 1;

    final int numGlyphs = d.getUint16(at('maxp') + 4);
    final int hhea = at('hhea');
    int ascent = d.getInt16(hhea + 4);
    int descent = d.getInt16(hhea + 6);
    final int metrics = d.getUint16(hhea + 34);
    if (metrics == 0 || metrics > numGlyphs) {
      throw const FormatException('The font has no horizontal metrics');
    }
    final int hmtx = at('hmtx');
    final Uint16List advances = Uint16List(numGlyphs);
    for (int g = 0; g < numGlyphs; g++) {
      advances[g] = d.getUint16(hmtx + 4 * (g < metrics ? g : metrics - 1));
    }
    final int locaNeeded = (numGlyphs + 1) * (longLoca ? 4 : 2);
    if (tables['loca']!.$2 < locaNeeded) {
      throw const FormatException('The loca table is cut short');
    }

    int capHeight = (ascent * 0.7).round();
    int weight = 400;
    bool subsettable = true;
    if (tables['OS/2'] case (final int os2, final int length)) {
      weight = d.getUint16(os2 + 4);
      final int fsType = d.getUint16(os2 + 8);
      if (fsType & 0x000F == 0x0002) {
        throw ArgumentError(
          'The licence of the font does not allow embedding it (fsType 2)',
        );
      }
      subsettable = fsType & 0x0100 == 0;
      if (length >= 72) {
        ascent = d.getInt16(os2 + 68);
        descent = d.getInt16(os2 + 70);
      }
      if (d.getUint16(os2) >= 2 && length >= 90) {
        final int cap = d.getInt16(os2 + 88);
        if (cap > 0) {
          capHeight = cap;
        }
      }
    }
    double italicAngle = 0;
    bool fixedPitch = false;
    if (tables['post'] case (
      final int post,
      final int length,
    ) when length >= 16) {
      italicAngle = d.getInt32(post + 4) / 65536;
      fixedPitch = d.getUint32(post + 12) != 0;
    }

    return PdfFont._(
      bytes: bytes,
      tables: tables,
      name: _postScriptName(d, tables['name']) ?? 'Embedded',
      glyphs: _cmap(d, at('cmap'), numGlyphs),
      advances: advances,
      unitsPerEm: unitsPerEm,
      numGlyphs: numGlyphs,
      longLoca: longLoca,
      subsettable: subsettable,
      box: box,
      ascent: ascent,
      descent: descent,
      capHeight: capHeight,
      italicAngle: italicAngle,
      weight: weight.clamp(100, 900),
      fixedPitch: fixedPitch,
    );
  }

  /// Name 6 of the `name` table, letters, digits and `-` only.
  static String? _postScriptName(ByteData d, (int, int)? table) {
    if (table == null) {
      return null;
    }
    final (int offset, _) = table;
    final int count = d.getUint16(offset + 2);
    final int strings = offset + d.getUint16(offset + 4);
    for (int i = 0; i < count; i++) {
      final int r = offset + 6 + 12 * i;
      final int platform = d.getUint16(r);
      if (d.getUint16(r + 6) != 6 || (platform != 1 && platform != 3)) {
        continue;
      }
      final int length = d.getUint16(r + 8);
      final int start = strings + d.getUint16(r + 10);
      final StringBuffer s = StringBuffer();
      if (platform == 3) {
        for (int j = 0; j + 1 < length; j += 2) {
          s.writeCharCode(d.getUint16(start + j));
        }
      } else {
        for (int j = 0; j < length; j++) {
          s.writeCharCode(d.getUint8(start + j));
        }
      }
      final String name = s.toString().replaceAll(RegExp('[^A-Za-z0-9-]'), '');
      if (name.isNotEmpty) {
        return name.length > 63 ? name.substring(0, 63) : name;
      }
    }
    return null;
  }

  /// The glyph of each character, from the best `cmap` subtable: a
  /// Unicode one of format 12 (all of Unicode), else of format 4 (the
  /// Basic Multilingual Plane).
  static Map<int, int> _cmap(ByteData d, int cmap, int numGlyphs) {
    final int count = d.getUint16(cmap + 2);
    int? best;
    int bestScore = 0;
    for (int i = 0; i < count; i++) {
      final int r = cmap + 4 + 8 * i;
      final int platform = d.getUint16(r);
      final int encoding = d.getUint16(r + 2);
      final int offset = cmap + d.getUint32(r + 4);
      final int format = d.getUint16(offset);
      final bool unicode =
          platform == 0 || (platform == 3 && (encoding == 1 || encoding == 10));
      final int score = !unicode
          ? 0
          : format == 12
          ? 2
          : format == 4
          ? 1
          : 0;
      if (score > bestScore) {
        best = offset;
        bestScore = score;
      }
    }
    if (best == null) {
      throw const FormatException('The font has no Unicode cmap');
    }
    final Map<int, int> glyphs = <int, int>{};
    void add(int rune, int glyph) {
      if (glyph != 0 && glyph < numGlyphs && rune <= 0x10FFFF) {
        glyphs[rune] = glyph;
      }
    }

    if (bestScore == 2) {
      final int groups = d.getUint32(best + 12);
      for (int i = 0; i < groups; i++) {
        final int g = best + 16 + 12 * i;
        final int start = d.getUint32(g);
        final int end = d.getUint32(g + 4);
        final int glyph = d.getUint32(g + 8);
        if (end < start || end > 0x10FFFF) {
          throw const FormatException('A cmap group is out of range');
        }
        for (int c = start; c <= end; c++) {
          add(c, glyph + c - start);
        }
      }
    } else {
      final int segments = d.getUint16(best + 6) ~/ 2;
      final int ends = best + 14;
      final int starts = ends + 2 * segments + 2;
      final int deltas = starts + 2 * segments;
      final int ranges = deltas + 2 * segments;
      for (int i = 0; i < segments; i++) {
        final int end = d.getUint16(ends + 2 * i);
        final int start = d.getUint16(starts + 2 * i);
        final int delta = d.getUint16(deltas + 2 * i);
        final int range = d.getUint16(ranges + 2 * i);
        for (int c = start; c <= end && c != 0xFFFF; c++) {
          if (range == 0) {
            add(c, (c + delta) & 0xFFFF);
          } else {
            final int g = d.getUint16(ranges + 2 * i + range + 2 * (c - start));
            if (g != 0) {
              add(c, (g + delta) & 0xFFFF);
            }
          }
        }
      }
    }
    return glyphs;
  }
}
