// A tiny TrueType font made here, for the tests of PdfFont: no font file
// in the repository. Squares for letters, one composite glyph.
import 'dart:typed_data';

/// The characters of [tinyFont] and their glyphs.
const Map<int, int> tinyGlyphs = <int, int>{
  0x20: 1, // space
  0x3F: 2, // ?
  0x41: 3, // A
  0x0416: 4, // Ж
  0x044F: 5, // я
  0x0531: 6, // Ա
  0x0576: 7, // ն
  0x0587: 8, // և, a composite of glyphs 9 and 10
  0x42: 10, // B
  0x5A: 11, // Z
};

/// The glyph of U+1F600 in [tinyFont] with `format12`.
const int tinyEmojiGlyph = 12;

/// Glyphs in [tinyFont].
const int tinyGlyphCount = 13;

/// The advance width of glyph [g] of [tinyFont], in its 1000 units a em.
int tinyAdvance(int g) => g == 1 ? 250 : 500 + g * 10;

/// A TrueType font of [tinyGlyphCount] glyphs: `TinyTest-Regular`, a
/// format 4 `cmap` (and a format 12 one with U+1F600 for [format12]),
/// [fsType] as its licence bits.
Uint8List tinyFont({bool format12 = false, int fsType = 0}) {
  // glyf and loca (short offsets).
  final BytesBuilder glyf = BytesBuilder();
  final List<int> loca = <int>[];
  for (int g = 0; g < tinyGlyphCount; g++) {
    loca.add(glyf.length);
    if (g == 1) {
      continue; // the space: no outline
    }
    final ByteData d;
    if (g == 8) {
      d = ByteData(10 + 8 + 8)
        ..setInt16(0, -1)
        ..setInt16(6, 600)
        ..setInt16(8, 700)
        // Glyph 9, more to come; then glyph 10 moved 300 units right.
        ..setUint16(10, 0x0001 | 0x0002 | 0x0020)
        ..setUint16(12, 9)
        ..setUint16(18, 0x0001 | 0x0002)
        ..setUint16(20, 10)
        ..setInt16(22, 300);
    } else {
      // A square, its width telling the glyphs apart.
      final int w = 100 + g * 10;
      d = ByteData(10 + 2 + 2 + 4 + 8 + 8)
        ..setInt16(0, 1)
        ..setInt16(6, w)
        ..setInt16(8, 700)
        ..setUint16(10, 3) // the last point of the contour
        ..setUint16(12, 0); // no instructions
      for (int i = 0; i < 4; i++) {
        d.setUint8(14 + i, 0x01); // on the curve, x and y as words
      }
      const List<int> dy = <int>[0, 700, 0, -700];
      final List<int> dx = <int>[0, 0, w, 0];
      for (int i = 0; i < 4; i++) {
        d
          ..setInt16(18 + 2 * i, dx[i])
          ..setInt16(26 + 2 * i, dy[i]);
      }
    }
    glyf.add(d.buffer.asUint8List());
    while (glyf.length % 4 != 0) {
      glyf.addByte(0);
    }
  }
  loca.add(glyf.length);
  final ByteData locaTable = ByteData(loca.length * 2);
  for (int i = 0; i < loca.length; i++) {
    locaTable.setUint16(i * 2, loca[i] ~/ 2);
  }

  final ByteData head = ByteData(54)
    ..setUint32(0, 0x00010000)
    ..setUint32(12, 0x5F0F3CF5)
    ..setUint16(18, 1000)
    ..setInt16(38, -200)
    ..setInt16(40, 900)
    ..setInt16(42, 800)
    ..setInt16(50, 0);
  final ByteData hhea = ByteData(36)
    ..setUint32(0, 0x00010000)
    ..setInt16(4, 800)
    ..setInt16(6, -200)
    ..setUint16(34, tinyGlyphCount);
  // The limits of the outlines too: the rasterizer of Windows (DirectWrite)
  // sizes its buffers from them and draws nothing with zeros, where
  // FreeType on Linux and macOS draws anyway.
  final ByteData maxp = ByteData(32)
    ..setUint32(0, 0x00010000)
    ..setUint16(4, tinyGlyphCount)
    ..setUint16(6, 4) // maxPoints: a square
    ..setUint16(8, 1) // maxContours
    ..setUint16(10, 8) // maxCompositePoints: two squares, glyph 8
    ..setUint16(12, 2) // maxCompositeContours
    ..setUint16(14, 2) // maxZones
    ..setUint16(28, 2) // maxComponentElements
    ..setUint16(30, 1); // maxComponentDepth
  final ByteData os2 = ByteData(96)
    ..setUint16(0, 4)
    ..setUint16(4, 400)
    ..setUint16(8, fsType)
    ..setInt16(68, 800)
    ..setInt16(70, -200)
    ..setInt16(88, 700);
  final ByteData post = ByteData(32)..setUint32(0, 0x00030000);
  final ByteData hmtx = ByteData(tinyGlyphCount * 4);
  for (int g = 0; g < tinyGlyphCount; g++) {
    hmtx.setUint16(g * 4, tinyAdvance(g));
  }
  const String psName = 'TinyTest-Regular';
  final ByteData name = ByteData(18 + psName.length * 2)
    ..setUint16(2, 1)
    ..setUint16(4, 18)
    ..setUint16(6, 3)
    ..setUint16(8, 1)
    ..setUint16(10, 0x409)
    ..setUint16(12, 6)
    ..setUint16(14, psName.length * 2);
  for (int i = 0; i < psName.length; i++) {
    name.setUint16(18 + i * 2, psName.codeUnitAt(i));
  }

  return _sfnt(<String, Uint8List>{
    'OS/2': os2.buffer.asUint8List(),
    'cmap': _cmap(format12: format12),
    'glyf': glyf.takeBytes(),
    'head': head.buffer.asUint8List(),
    'hhea': hhea.buffer.asUint8List(),
    'hmtx': hmtx.buffer.asUint8List(),
    'loca': locaTable.buffer.asUint8List(),
    'maxp': maxp.buffer.asUint8List(),
    'name': name.buffer.asUint8List(),
    'post': post.buffer.asUint8List(),
  });
}

/// A `cmap` of [tinyGlyphs]: format 4, a segment a character; with
/// [format12] a format 12 subtable too, with U+1F600.
Uint8List _cmap({required bool format12}) {
  final List<int> chars = tinyGlyphs.keys.toList()..sort();
  final int segments = chars.length + 1;
  final ByteData f4 = ByteData(16 + segments * 8)
    ..setUint16(0, 4)
    ..setUint16(2, 16 + segments * 8)
    ..setUint16(6, segments * 2);
  const int ends = 14;
  final int starts = ends + segments * 2 + 2;
  final int deltas = starts + segments * 2;
  for (int i = 0; i < segments; i++) {
    final int c = i < chars.length ? chars[i] : 0xFFFF;
    final int g = i < chars.length ? tinyGlyphs[c]! : 0;
    f4
      ..setUint16(ends + i * 2, c)
      ..setUint16(starts + i * 2, c)
      ..setUint16(deltas + i * 2, i < chars.length ? (g - c) & 0xFFFF : 1);
  }
  final Map<int, int> all = <int, int>{...tinyGlyphs, 0x1F600: tinyEmojiGlyph};
  final List<int> allChars = all.keys.toList()..sort();
  final ByteData f12 = ByteData(16 + allChars.length * 12)
    ..setUint16(0, 12)
    ..setUint32(4, 16 + allChars.length * 12)
    ..setUint32(12, allChars.length);
  for (int i = 0; i < allChars.length; i++) {
    f12
      ..setUint32(16 + i * 12, allChars[i])
      ..setUint32(20 + i * 12, allChars[i])
      ..setUint32(24 + i * 12, all[allChars[i]]!);
  }
  final int count = format12 ? 2 : 1;
  final int first = 4 + count * 8;
  final BytesBuilder b = BytesBuilder();
  final ByteData index = ByteData(first)
    ..setUint16(2, count)
    ..setUint16(4, 3)
    ..setUint16(6, 1)
    ..setUint32(8, first);
  if (format12) {
    index
      ..setUint16(12, 3)
      ..setUint16(14, 10)
      ..setUint32(16, first + f4.lengthInBytes);
  }
  b
    ..add(index.buffer.asUint8List())
    ..add(f4.buffer.asUint8List());
  if (format12) {
    b.add(f12.buffer.asUint8List());
  }
  return b.takeBytes();
}

/// [tables] as a font file, without checksums.
Uint8List _sfnt(Map<String, Uint8List> tables) {
  final List<String> tags = tables.keys.toList()..sort();
  final BytesBuilder b = BytesBuilder();
  final ByteData header = ByteData(12 + 16 * tags.length)
    ..setUint32(0, 0x00010000)
    ..setUint16(4, tags.length);
  int at = header.lengthInBytes;
  for (int i = 0; i < tags.length; i++) {
    for (int c = 0; c < 4; c++) {
      header.setUint8(12 + 16 * i + c, tags[i].codeUnitAt(c));
    }
    header
      ..setUint32(12 + 16 * i + 8, at)
      ..setUint32(12 + 16 * i + 12, tables[tags[i]]!.length);
    at += (tables[tags[i]]!.length + 3) & ~3;
  }
  b.add(header.buffer.asUint8List());
  for (final String t in tags) {
    b.add(tables[t]!);
    while (b.length % 4 != 0) {
      b.addByte(0);
    }
  }
  return b.takeBytes();
}

/// The tables of the TrueType file [font]: offset and length by tag.
Map<String, (int, int)> fontTables(Uint8List font) {
  final ByteData d = ByteData.sublistView(font);
  return <String, (int, int)>{
    for (int i = 0; i < d.getUint16(4); i++)
      String.fromCharCodes(font.sublist(12 + 16 * i, 16 + 16 * i)): (
        d.getUint32(20 + 16 * i),
        d.getUint32(24 + 16 * i),
      ),
  };
}

/// The length of each glyph's outline in [font], from its `loca`.
List<int> glyphLengths(Uint8List font) {
  final ByteData d = ByteData.sublistView(font);
  final Map<String, (int, int)> t = fontTables(font);
  final bool long = d.getInt16(t['head']!.$1 + 50) == 1;
  final int n = d.getUint16(t['maxp']!.$1 + 4);
  final int loca = t['loca']!.$1;
  int at(int g) =>
      long ? d.getUint32(loca + 4 * g) : d.getUint16(loca + 2 * g) * 2;
  return <int>[for (int g = 0; g < n; g++) at(g + 1) - at(g)];
}
