// Text on a card sits in the middle of its band: the ink of the capitals,
// measured in the PNG (BarcodeView paints the same way), and the layout the
// SVG and the PDF draw from.
@Tags(<String>['native'])
library;

import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/flutter_zxing.dart';
import 'package:flutter_zxing/src/rendering/frame_layout.dart';
import 'package:flutter_zxing/src/writing/symbol_layout.dart';

import '../rendering/tiny_font.dart';

/// Capitals of the tiny font: squares from the baseline to 0.7 em, its
/// cap height.
const TextStyle _tiny = TextStyle(
  fontFamily: 'TinyTest',
  fontWeight: FontWeight.w400,
  color: Color(0xFFFF0000),
);

const Color _blue = Color(0xFF1D4ED8);

/// The pixels of [png], as RGBA, with its width and height.
Future<(ByteData, int, int)> _pixels(Uint8List png) async {
  final ui.Codec codec = await ui.instantiateImageCodec(png);
  final ui.Image image = (await codec.getNextFrame()).image;
  final ByteData rgba = (await image.toByteData())!;
  final (int, int) size = (image.width, image.height);
  image.dispose();
  return (rgba, size.$1, size.$2);
}

/// Rows of the band under the code and of the ink in it, in pixels: the
/// first row of the band (under the code's ground, or under its last dark
/// module), the first and last rows of red ink, and the card's last row.
Future<(int, int, int, int)> _band(
  Uint8List png, {
  required bool ground,
}) async {
  final (ByteData rgba, int w, int h) = await _pixels(png);
  int at(int x, int y) => (y * w + x) * 4;
  bool red(int x, int y) {
    final int i = at(x, y);
    return rgba.getUint8(i) > 200 &&
        rgba.getUint8(i + 1) < 120 &&
        rgba.getUint8(i + 3) > 200;
  }

  bool white(int x, int y) {
    final int i = at(x, y);
    return rgba.getUint8(i) > 240 &&
        rgba.getUint8(i + 1) > 240 &&
        rgba.getUint8(i + 2) > 240;
  }

  bool dark(int x, int y) {
    final int i = at(x, y);
    return rgba.getUint8(i) < 60 &&
        rgba.getUint8(i + 1) < 60 &&
        rgba.getUint8(i + 2) < 60 &&
        rgba.getUint8(i + 3) > 200;
  }

  int inkTop = -1;
  int inkBottom = -1;
  for (int y = 0; y < h; y++) {
    for (int x = 0; x < w; x++) {
      if (red(x, y)) {
        if (inkTop < 0) {
          inkTop = y;
        }
        inkBottom = y;
        break;
      }
    }
  }
  if (inkTop < 0) {
    // Says what was drawn instead, for a platform where the caption is
    // missing: the colors of the picture, most used first.
    final Map<int, int> colors = <int, int>{};
    for (int i = 0; i < w * h * 4; i += 4) {
      final int c = rgba.getUint32(i);
      colors[c] = (colors[c] ?? 0) + 1;
    }
    final List<MapEntry<int, int>> most = colors.entries.toList()
      ..sort(
        (MapEntry<int, int> a, MapEntry<int, int> b) =>
            b.value.compareTo(a.value),
      );
    fail(
      'the caption is not drawn in the ${w}x$h PNG; its colors (RGBA): '
      '${most.take(8).map((MapEntry<int, int> e) => '${e.key.toRadixString(16).padLeft(8, '0')}'
          ' x${e.value}').join(', ')}',
    );
  }
  final int mid = w ~/ 2;
  int bandTop = 0;
  for (int y = inkTop - 1; y >= 0; y--) {
    bool edge = false;
    for (int x = 0; x < w && !edge; x++) {
      edge = ground ? white(x, y) : dark(x, y);
    }
    if (edge) {
      bandTop = y + 1;
      break;
    }
  }
  int cardBottom = h - 1;
  while (cardBottom > 0 && rgba.getUint8(at(mid, cardBottom) + 3) < 128) {
    cardBottom--;
  }
  return (bandTop, inkTop, inkBottom, cardBottom);
}

void main() {
  const String url = 'https://t.me/flutterdev';
  const BarcodeWriter qr = BarcodeWriter(BarcodeFormat.qrCode);

  setUpAll(() async {
    final FontLoader loader = FontLoader('TinyTest')
      ..addFont(Future<ByteData>.value(ByteData.sublistView(tinyFont())));
    await loader.load();
  });

  group('PNG ink', () {
    for (final (String name, BarcodeStyle style, bool ground)
        in <(String, BarcodeStyle, bool)>[
          (
            "a card of another color: between the code's ground and the "
                "card's edge",
            const BarcodeStyle(
              caption: BarcodeCaption('AB', style: _tiny),
              card: BarcodeCard(color: _blue),
            ),
            true,
          ),
          (
            "a card of the background's color: between the code and the "
                "card's edge",
            const BarcodeStyle(
              caption: BarcodeCaption('AB', style: _tiny),
              card: BarcodeCard(),
            ),
            false,
          ),
          (
            'large text on a dark card',
            BarcodeStyle.classic.copyWith(
              caption: () =>
                  const BarcodeCaption('ZAB', style: _tiny, size: 0.11),
              card: () =>
                  const BarcodeCard(color: Color(0xFF0E1218), padding: 0.15),
            ),
            true,
          ),
        ]) {
      test(name, () async {
        final Uint8List png = await style.encodePng(url, moduleSize: 8);
        final (int top, int inkTop, int inkBottom, int bottom) = await _band(
          png,
          ground: ground,
        );
        final int above = inkTop - top;
        final int below = bottom - inkBottom;
        expect(above, greaterThan(8), reason: 'room above the text');
        expect(
          (above - below).abs(),
          lessThanOrEqualTo(2),
          reason: 'above $above px, below $below px',
        );
        expect((await const BarcodeReader().read(png))?.text, url);
      });
    }
  });

  group('layout, as the SVG and the PDF draw it', () {
    late SymbolLayout code;
    setUpAll(() async => code = SymbolLayout(await qr.encode(url)));

    test("a caption: as far from the ground as from the card's edge", () {
      final FrameLayout frame = FrameLayout(
        code,
        const BarcodeStyle(
          caption: BarcodeCaption('@durov'),
          card: BarcodeCard(color: _blue),
        ),
      );
      expect(frame.ownGround, isTrue);
      final FrameText t = frame.caption!;
      final double above = t.rect.top + t.inkTop - frame.codeRect.bottom;
      final double below = frame.height - (t.rect.top + t.inkBottom);
      expect(above, closeTo(below, 1e-9));
      expect(above, greaterThan(0));
      // The SVG writes each line at the box's top plus its baseline.
      expect(t.inkBottom, t.lines.single.$2);
    });

    test("a title: as far from the card's edge as from the ground", () {
      final FrameLayout frame = FrameLayout(
        code,
        const BarcodeStyle(
          title: BarcodeCaption('SCAN ME'),
          card: BarcodeCard(color: _blue),
        ),
      );
      final FrameText t = frame.title!;
      final double above = t.rect.top + t.inkTop;
      final double below = frame.codeRect.top - (t.rect.top + t.inkBottom);
      expect(above, closeTo(below, 1e-9));
    });

    test('on a card of its own color, the ink stays out of the quiet '
        'zone', () {
      final double q = code.quietZone.toDouble();
      final FrameLayout frame = FrameLayout(
        code,
        const BarcodeStyle(
          title: BarcodeCaption('Studio'),
          caption: BarcodeCaption('@durov'),
          card: BarcodeCard(),
        ),
      );
      expect(frame.ownGround, isFalse);
      final FrameText c = frame.caption!;
      final FrameText t = frame.title!;
      expect(
        c.rect.top + c.inkTop,
        greaterThanOrEqualTo(frame.codeRect.bottom - 1e-9),
      );
      expect(t.rect.bottom, lessThanOrEqualTo(frame.codeRect.top + 1e-9));
      // Modules end q inside the code's box.
      final double above = c.rect.top + c.inkTop - (frame.codeRect.bottom - q);
      final double below = frame.height - (c.rect.top + c.inkBottom);
      expect(above, closeTo(below, 1e-9));
    });
  });
}
