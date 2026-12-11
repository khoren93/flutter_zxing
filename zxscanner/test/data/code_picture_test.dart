import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:image/image.dart' as img;
import 'package:zxscanner/data/code_picture.dart';

/// A barcode of [format] as a scanner reports it, with [symbol] when the
/// reader sampled its modules.
Barcode _barcode(BarcodeFormat format, String text, {BarcodeSymbol? symbol}) =>
    Barcode(
      format: format,
      text: text,
      bytes: Uint8List.fromList(text.codeUnits),
      position: const BarcodePosition(
        topLeft: Offset.zero,
        topRight: Offset(10, 0),
        bottomRight: Offset(10, 10),
        bottomLeft: Offset(0, 10),
      ),
      symbol: symbol,
    );

/// Modules of [width] × [height], dark at random.
Uint8List _modules(int width, int height, int seed) {
  final math.Random random = math.Random(seed);
  return Uint8List.fromList(<int>[
    for (int i = 0; i < width * height; i++)
      if (random.nextBool()) 1 else 0,
  ]);
}

/// RGBA pixels of a camera-like cut-out of a linear code: bars of random
/// widths, soft edges, uneven light and noise.
Uint8List _cutOutPixels(int width, int height, int seed) {
  final math.Random random = math.Random(seed);
  final List<bool> dark = <bool>[];
  bool on = false;
  while (dark.length < width) {
    final int run = 2 + random.nextInt(8);
    for (int i = 0; i < run; i++) {
      dark.add(on);
    }
    on = !on;
  }
  final Uint8List rgba = Uint8List(width * height * 4);
  for (int y = 0; y < height; y++) {
    for (int x = 0; x < width; x++) {
      final bool bar = y > height * 0.1 && y < height * 0.9 && dark[x];
      final double light = 200 + 40 * x / width;
      final double v = (bar ? 40 : light) + random.nextInt(25) - 12;
      final int i = (y * width + x) * 4;
      rgba[i] = rgba[i + 1] = rgba[i + 2] = v.round().clamp(0, 255);
      rgba[i + 3] = 255;
    }
  }
  return rgba;
}

Future<ui.Image> _image(Uint8List rgba, int width, int height) async {
  final ui.ImmutableBuffer buffer = await ui.ImmutableBuffer.fromUint8List(
    rgba,
  );
  final ui.ImageDescriptor descriptor = ui.ImageDescriptor.raw(
    buffer,
    width: width,
    height: height,
    pixelFormat: ui.PixelFormat.rgba8888,
  );
  final ui.Codec codec = await descriptor.instantiateCodec();
  final ui.Image image = (await codec.getNextFrame()).image;
  codec.dispose();
  descriptor.dispose();
  buffer.dispose();
  return image;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('modules', () {
    for (final (int w, int h) in <(int, int)>[
      (21, 21),
      (29, 29),
      (43, 7),
      (11, 11),
      (177, 177),
    ]) {
      test('$w × $h pack into a bit each and read back', () {
        final Uint8List modules = _modules(w, h, w * h);
        final Uint8List bytes = ModulePicture(w, h, modules).bytes;
        expect(bytes.length, 5 + (w * h + 7) ~/ 8);
        final CodePicture? back = CodePicture.read(bytes);
        expect(back, isA<ModulePicture>());
        final ModulePicture read = back! as ModulePicture;
        expect((read.width, read.height), (w, h));
        expect(read.modules, modules);
      });
    }

    test('a QR code of version 3 takes 111 bytes', () {
      expect(ModulePicture(29, 29, _modules(29, 29, 1)).bytes, hasLength(111));
    });

    test('broken bytes read as no picture', () {
      final Uint8List good = ModulePicture(21, 21, _modules(21, 21, 2)).bytes;
      expect(CodePicture.read(null), isNull);
      expect(CodePicture.read(Uint8List(0)), isNull);
      expect(CodePicture.read(Uint8List.sublistView(good, 0, 30)), isNull);
      expect(CodePicture.read(Uint8List.fromList(<int>[9, 1, 2, 3])), isNull);
      expect(
        CodePicture.read(Uint8List.fromList(<int>[1, 0, 0, 0, 0])),
        isNull,
      );
    });

    test('a matrix code keeps the modules the reader sampled', () async {
      final Uint8List modules = _modules(25, 25, 3);
      final Barcode qr = _barcode(
        BarcodeFormat.qrCode,
        'https://pub.dev',
        symbol: BarcodeSymbol(
          format: BarcodeFormat.qrCode,
          width: 25,
          height: 25,
          modules: modules,
          quietZone: 4,
        ),
      );
      bool asked = false;
      final Uint8List? picture = await pictureOf(
        qr,
        cutOut: () async {
          asked = true;
          return null;
        },
      );
      expect(asked, isFalse, reason: 'no cut-out for a matrix code');
      final BarcodeSymbol? symbol = keptSymbol(picture, BarcodeFormat.qrCode);
      expect(symbol?.modules, modules);
      expect((symbol?.width, symbol?.format), (25, BarcodeFormat.qrCode));
      // History draws it as the scanner did.
      expect(
        BarcodeThumbnail.needsCutOut(
          _barcode(BarcodeFormat.qrCode, 'https://pub.dev', symbol: symbol),
        ),
        isFalse,
      );
    });
  });

  group('cut-outs', () {
    test('EAN-13 keeps nothing: it is drawn again exactly', () async {
      bool asked = false;
      final Uint8List? picture = await pictureOf(
        _barcode(BarcodeFormat.ean13, '5901234123457'),
        cutOut: () async {
          asked = true;
          return null;
        },
      );
      expect(picture, isNull);
      expect(asked, isFalse);
    });

    test('Code 128 keeps the cut-out as a PNG of 16 greys', () async {
      final Uint8List rgba = _cutOutPixels(360, 120, 4);
      final ui.Image image = await _image(rgba, 360, 120);
      final Uint8List? picture = await pictureOf(
        _barcode(BarcodeFormat.code128, 'LOT-42'),
        cutOut: () async => image,
      );
      expect(image.debugDisposed, isTrue, reason: 'disposed once read');
      final CodePicture? read = CodePicture.read(picture);
      expect(read, isA<CutOutPicture>());
      final Uint8List png = (read! as CutOutPicture).png;
      final img.PngDecoder decoder = img.PngDecoder();
      final img.Image decoded = decoder.decode(png)!;
      expect((decoded.width, decoded.height), (360, 120));
      expect(decoded.numChannels, 1);
      expect(decoded.bitsPerChannel, 4);
      expect(png.length, lessThan(16 * 1024));
      // Flutter shows it on every platform.
      final ui.Codec codec = await ui.instantiateImageCodec(png);
      final ui.Image shown = (await codec.getNextFrame()).image;
      expect((shown.width, shown.height), (360, 120));
      shown.dispose();
      codec.dispose();
    });

    test('without a cut-out, a Code 128 keeps nothing', () async {
      expect(
        await pictureOf(_barcode(BarcodeFormat.code128, 'LOT-42')),
        isNull,
      );
      expect(
        await pictureOf(
          _barcode(BarcodeFormat.code128, 'LOT-42'),
          cutOut: () async => null,
        ),
        isNull,
      );
    });

    test('a large cut-out is made smaller, its greys kept', () {
      final Uint8List png = grayPng(_cutOutPixels(1200, 300, 5), 1200, 300);
      final img.Image decoded = img.decodePng(png)!;
      expect((decoded.width, decoded.height), (CutOutPicture.maxSide, 128));
      // Dark bars stay dark, the paper light.
      final List<num> greys = <num>[
        for (int x = 0; x < decoded.width; x++) decoded.getPixel(x, 64).r,
      ];
      expect(greys.reduce(math.min), lessThan(5));
      expect(greys.reduce(math.max), greaterThan(11));
    });
  });
}
