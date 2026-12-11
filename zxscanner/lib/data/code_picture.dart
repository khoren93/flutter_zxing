import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_zxing/scanner.dart';
import 'package:image/image.dart' as img;

/// The picture of a code as it was scanned, kept in History
/// (`Codes.picture`) so that History shows the code itself, not one drawn
/// again from its text that could differ. Pictured as the library's
/// `BarcodeThumbnail` does:
///
/// * a matrix code (QR, Micro QR, rMQR, Data Matrix, Aztec): the modules
///   the reader sampled, drawn sharp at any size ([ModulePicture]);
/// * EAN-13, EAN-8, UPC-A, UPC-E and ITF: nothing, they are drawn again
///   exactly from their digits;
/// * anything else (Code 128, PDF417, DataBar, a code with an add-on…): the
///   camera's straightened cut-out of the code alone, grayscale
///   ([CutOutPicture]).
///
/// Stored as one byte telling which, then the picture.
sealed class CodePicture {
  const CodePicture();

  /// The picture stored as [bytes], or `null` for none or bytes this
  /// version cannot read.
  static CodePicture? read(Uint8List? bytes) {
    if (bytes == null || bytes.isEmpty) {
      return null;
    }
    return switch (bytes[0]) {
      ModulePicture._tag => ModulePicture._read(bytes),
      CutOutPicture._tag when bytes.length > 1 => CutOutPicture(
        Uint8List.sublistView(bytes, 1),
      ),
      _ => null,
    };
  }

  /// As stored.
  Uint8List get bytes;
}

/// The modules of a matrix code, one bit each, row by row: a QR code of
/// version 3 takes 111 bytes, the largest one 3.9 KB.
final class ModulePicture extends CodePicture {
  ModulePicture(this.width, this.height, this.modules)
    : assert(modules.length == width * height, 'One byte a module');

  /// The modules of [barcode] when it is pictured by them; `null` for
  /// other codes.
  static ModulePicture? of(Barcode barcode) {
    final BarcodeSymbol? symbol = barcode.symbol;
    if (symbol == null ||
        barcode.format == BarcodeFormat.maxiCode ||
        symbol.width > _maxSide ||
        symbol.height > _maxSide) {
      return null;
    }
    return ModulePicture(symbol.width, symbol.height, symbol.modules);
  }

  static const int _tag = 1;

  /// Larger than any matrix code: guards against broken bytes.
  static const int _maxSide = 4096;

  /// Width and height in modules.
  final int width;
  final int height;

  /// One byte a module, row by row: non-zero is dark.
  final Uint8List modules;

  static ModulePicture? _read(Uint8List bytes) {
    if (bytes.length < 5) {
      return null;
    }
    final int width = bytes[1] << 8 | bytes[2];
    final int height = bytes[3] << 8 | bytes[4];
    if (width == 0 ||
        height == 0 ||
        width > _maxSide ||
        height > _maxSide ||
        bytes.length != 5 + (width * height + 7) ~/ 8) {
      return null;
    }
    final Uint8List modules = Uint8List(width * height);
    for (int i = 0; i < modules.length; i++) {
      modules[i] = bytes[5 + (i >> 3)] >> (7 - (i & 7)) & 1;
    }
    return ModulePicture(width, height, modules);
  }

  @override
  Uint8List get bytes {
    final Uint8List out = Uint8List(5 + (modules.length + 7) ~/ 8)
      ..[0] = _tag
      ..[1] = width >> 8
      ..[2] = width & 0xFF
      ..[3] = height >> 8
      ..[4] = height & 0xFF;
    for (int i = 0; i < modules.length; i++) {
      if (modules[i] != 0) {
        out[5 + (i >> 3)] |= 0x80 >> (i & 7);
      }
    }
    return out;
  }

  /// The modules as a symbol of [format], for `BarcodeView.symbol` and
  /// `BarcodeThumbnail`.
  BarcodeSymbol symbol(BarcodeFormat format) => BarcodeSymbol(
    format: format,
    width: width,
    height: height,
    modules: modules,
  );
}

/// The camera's cut-out of a code: a grayscale PNG of 16 grey levels, at
/// most [maxSide] pixels on its longest side. A few KB: half a JPEG of the
/// same cut-out, with the edges of the bars kept as they were.
final class CutOutPicture extends CodePicture {
  const CutOutPicture(this.png);

  static const int _tag = 2;

  /// The longest side kept, in pixels; the library's cut-outs are smaller.
  static const int maxSide = 512;

  /// The image file.
  final Uint8List png;

  /// [image] as a picture to keep; `null` if its pixels cannot be read.
  static Future<CutOutPicture?> ofImage(ui.Image image) async {
    final ByteData? rgba = await image.toByteData();
    if (rgba == null) {
      return null;
    }
    return CutOutPicture(
      grayPng(rgba.buffer.asUint8List(), image.width, image.height),
    );
  }

  @override
  Uint8List get bytes {
    final Uint8List out = Uint8List(png.length + 1)..[0] = _tag;
    out.setRange(1, out.length, png);
    return out;
  }
}

/// [rgba] pixels of [width] × [height] as a PNG of 16 grey levels, made
/// smaller to [CutOutPicture.maxSide] when larger: each pixel the average
/// of those it covers.
Uint8List grayPng(Uint8List rgba, int width, int height) {
  final double scale = math.min(
    1,
    CutOutPicture.maxSide / math.max(width, height),
  );
  final int w = math.max(1, (width * scale).round());
  final int h = math.max(1, (height * scale).round());
  final img.Image out = img.Image(
    width: w,
    height: h,
    numChannels: 1,
    format: img.Format.uint4,
  );
  for (int y = 0; y < h; y++) {
    final int y0 = y * height ~/ h;
    final int y1 = math.max(y0 + 1, (y + 1) * height ~/ h);
    for (int x = 0; x < w; x++) {
      final int x0 = x * width ~/ w;
      final int x1 = math.max(x0 + 1, (x + 1) * width ~/ w);
      int sum = 0;
      for (int sy = y0; sy < y1; sy++) {
        for (int sx = x0; sx < x1; sx++) {
          final int i = (sy * width + sx) * 4;
          // Luma; the cut-outs are grey already.
          sum += (rgba[i] * 77 + rgba[i + 1] * 150 + rgba[i + 2] * 29) >> 8;
        }
      }
      final int grey = sum ~/ ((y1 - y0) * (x1 - x0));
      out.setPixelR(x, y, (grey * 15 + 127) ~/ 255);
    }
  }
  return img.encodePng(out, level: 9);
}

/// The picture History keeps of [barcode]: its modules, nothing for a code
/// drawn again exactly, or the image [cutOut] gives (disposed here). `null`
/// when there is nothing to keep.
Future<Uint8List?> pictureOf(
  Barcode barcode, {
  Future<ui.Image?> Function()? cutOut,
}) async {
  if (ModulePicture.of(barcode) case final ModulePicture modules) {
    return modules.bytes;
  }
  if (cutOut == null || !BarcodeThumbnail.needsCutOut(barcode)) {
    return null;
  }
  final ui.Image? image = await cutOut();
  if (image == null) {
    return null;
  }
  try {
    return (await CutOutPicture.ofImage(image))?.bytes;
  } finally {
    image.dispose();
  }
}

/// The modules kept of a code of [format] as a symbol, or `null`.
BarcodeSymbol? keptSymbol(Uint8List? picture, BarcodeFormat format) =>
    switch (CodePicture.read(picture)) {
      final ModulePicture modules => modules.symbol(format),
      _ => null,
    };
