// The 3.x API on the real engine, beyond the end-to-end checks of
// example/integration_test/ffi.dart: camera frames, every 3.x pixel
// format, image files stb does not read, other isolates.
@Tags(<String>['native'])
library;

import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/flutter_zxing.dart';
import 'package:flutter_zxing/src/legacy/zxing_native.dart'
    show debugOpenSyncContexts;
import 'package:image/image.dart' as imglib;

/// A QR code of [text] as one byte per pixel, [size] x [size].
Encode _qr(String text, {int size = 120}) {
  final Encode encode = zx.encodeBarcode(
    contents: text,
    params: EncodeParams(width: size, height: size, margin: 10),
  );
  expect(encode.isValid, isTrue, reason: encode.error);
  return encode;
}

/// [encode] pasted at ([left], [top]) of a white [width] x [height] image
/// with [bytesPerPixel] bytes per pixel and [rowPadding] extra bytes per row.
Uint8List _canvas(
  Encode encode, {
  required int width,
  required int height,
  int left = 0,
  int top = 0,
  int bytesPerPixel = 1,
  int rowPadding = 0,
}) {
  final int stride = width * bytesPerPixel + rowPadding;
  final Uint8List out = Uint8List(stride * height)
    ..fillRange(0, stride * height, 255);
  for (int y = 0; y < encode.height!; y++) {
    for (int x = 0; x < encode.width!; x++) {
      final int v = encode.data![y * encode.width! + x];
      final int i = (top + y) * stride + (left + x) * bytesPerPixel;
      out.fillRange(i, i + bytesPerPixel, v);
    }
  }
  return out;
}

/// EAN and UPC, whose text zxing-cpp reports as EAN-13 digits.
const int _retail = Format.ean8 | Format.ean13 | Format.upca | Format.upce;

CameraImage _frame(
  Uint8List bytes, {
  required int width,
  required int height,
  required int bytesPerRow,
  ImageFormatGroup group = ImageFormatGroup.yuv420,
}) => CameraImage.fromPlatformInterface(
  CameraImageData(
    format: CameraImageFormat(group, raw: 0),
    planes: <CameraImagePlane>[
      CameraImagePlane(bytes: bytes, bytesPerRow: bytesPerRow),
    ],
    width: width,
    height: height,
  ),
);

void main() {
  group('camera frames', () {
    late Encode qr;
    late CameraImage yuv;

    setUpAll(() {
      qr = _qr('camera');
      // A padded luminance plane, the code in the bottom-right corner.
      yuv = _frame(
        _canvas(
          qr,
          width: 320,
          height: 240,
          left: 180,
          top: 100,
          rowPadding: 64,
        ),
        width: 320,
        height: 240,
        bytesPerRow: 320 + 64,
      );
    });

    test('need startCameraProcessing', () async {
      await expectLater(
        zx.processCameraImage(yuv, DecodeParams()),
        throwsStateError,
      );
    });

    test('are read in full-frame coordinates, cropped', () async {
      await zx.startCameraProcessing();
      try {
        final Code code = await zx.processCameraImage(
          yuv,
          DecodeParams(
            width: 320,
            height: 240,
            cropLeft: 160,
            cropTop: 80,
            cropWidth: 160,
            cropHeight: 160,
          ),
        );
        expect(code.isValid, isTrue, reason: code.error);
        expect(code.text, 'camera');
        expect(code.source, CodeSource.camera);
        expect(code.position!.imageWidth, 320);
        expect(code.position!.topLeftX, greaterThanOrEqualTo(180));

        // Outside the crop: nothing.
        final Code outside = await zx.processCameraImage(
          yuv,
          DecodeParams(cropWidth: 100, cropHeight: 100),
        );
        expect(outside.isValid, isFalse);

        final Codes codes = await zx.processCameraImageMulti(
          yuv,
          DecodeParams(),
        );
        expect(codes.codes.map((Code c) => c.text), <String>['camera']);
      } finally {
        zx.stopCameraProcessing();
      }
    });

    test('BGRA frames are read', () async {
      await zx.startCameraProcessing();
      try {
        final CameraImage bgra = _frame(
          _canvas(
            qr,
            width: 160,
            height: 160,
            bytesPerPixel: 4,
            rowPadding: 16,
          ),
          width: 160,
          height: 160,
          bytesPerRow: 160 * 4 + 16,
          group: ImageFormatGroup.bgra8888,
        );
        final Code code = await zx.processCameraImage(
          bgra,
          DecodeParams(imageFormat: cameraImageFormat(bgra)),
        );
        expect(code.text, 'camera');
      } finally {
        zx.stopCameraProcessing();
      }
    });

    test('processing runs until the last user stops', () async {
      await zx.startCameraProcessing();
      await zx.startCameraProcessing();
      zx.stopCameraProcessing();
      expect(
        (await zx.processCameraImage(yuv, DecodeParams())).isValid,
        isTrue,
      );
      zx.stopCameraProcessing();
      await expectLater(
        zx.processCameraImage(yuv, DecodeParams()),
        throwsStateError,
      );
    });

    test('a frame still being read when processing stops fails', () async {
      await zx.startCameraProcessing();
      final Future<Code> pending = zx.processCameraImage(yuv, DecodeParams());
      zx.stopCameraProcessing();
      await expectLater(pending, throwsStateError);
    });
  });

  test('every 3.x pixel format is read', () {
    final Encode qr = _qr('pixels', size: 90);
    for (final (int format, int bytesPerPixel) in <(int, int)>[
      (ImageFormat.lum, 1),
      (ImageFormat.lumA, 2),
      (ImageFormat.rgb, 3),
      (ImageFormat.bgr, 3),
      (ImageFormat.rgba, 4),
      (ImageFormat.argb, 4),
      (ImageFormat.bgra, 4),
      (ImageFormat.abgr, 4),
    ]) {
      final Code code = zx.readBarcode(
        _canvas(qr, width: 90, height: 90, bytesPerPixel: bytesPerPixel),
        DecodeParams(imageFormat: format, width: 90, height: 90),
      );
      expect(code.text, 'pixels', reason: format.toRadixString(16));
    }
  });

  test(
    'image files stb does not read are decoded with package:image',
    () async {
      final Encode qr = _qr('fallback');
      final imglib.Image image = imglib.Image(
        width: qr.width!,
        height: qr.height!,
      );
      for (int y = 0; y < qr.height!; y++) {
        for (int x = 0; x < qr.width!; x++) {
          final int v = qr.data![y * qr.width! + x];
          image.setPixelRgb(x, y, v, v, v);
        }
      }
      final Directory dir = Directory.systemTemp.createTempSync(
        'zx_native_test',
      );
      try {
        for (final (String name, List<int> bytes) in <(String, List<int>)>[
          ('symbol.tiff', imglib.encodeTiff(image)),
          ('symbol.tga', imglib.encodeTga(image)),
        ]) {
          final File file = File('${dir.path}/$name')..writeAsBytesSync(bytes);
          final Code code = await zx.readBarcodeImagePathString(
            file.path,
            DecodeParams(),
          );
          expect(code.text, 'fallback', reason: '$name: ${code.error}');
          final Codes codes = await zx.readBarcodesImagePathString(
            file.path,
            DecodeParams(),
          );
          expect(codes.codes.map((Code c) => c.text), <String>['fallback']);
        }
      } finally {
        dir.deleteSync(recursive: true);
      }
    },
  );

  test(
    'an image too large for the engine is not decoded another way',
    () async {
      // 65536 pixels wide: package:image would decode it, and the engine read
      // it without its size limit.
      final List<int> png = imglib.encodePng(
        imglib.Image(width: 65536, height: 1, numChannels: 1),
      );
      final Directory dir = Directory.systemTemp.createTempSync(
        'zx_native_test',
      );
      try {
        final File file = File('${dir.path}/wide.png')..writeAsBytesSync(png);
        final Code code = await zx.readBarcodeImagePathString(
          file.path,
          DecodeParams(),
        );
        expect(code.error, contains('Image too large: 65536 x 1 pixels'));
        final Codes codes = await zx.readBarcodesImagePathString(
          file.path,
          DecodeParams(),
        );
        expect(codes.error, contains('Image too large'));
      } finally {
        dir.deleteSync(recursive: true);
      }
    },
  );

  group('a file read with package:image', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('zx_native_test'));
    tearDown(() => dir.deleteSync(recursive: true));

    Future<Code> read(String name, List<int> bytes) =>
        zx.readBarcodeImagePathString(
          (File('${dir.path}/$name')..writeAsBytesSync(bytes)).path,
          DecodeParams(),
        );

    test('is not decoded if its image is too large', () async {
      // The header of a TGA file of 20000 x 20000 pixels and one run of white
      // pixels.
      final Uint8List tga = Uint8List(22)
        ..[2] = 10
        ..[16] = 24
        ..[17] = 0x20
        ..fillRange(18, 22, 255);
      ByteData.sublistView(tga)
        ..setUint16(12, 20000, Endian.little)
        ..setUint16(14, 20000, Endian.little);
      final Code code = await read('large.tga', tga);
      expect(code.error, contains('Image too large: 20000 x 20000 pixels'));
      final Codes codes = await zx.readBarcodesImagePathString(
        '${dir.path}/large.tga',
        DecodeParams(),
      );
      expect(codes.error, contains('Image too large'));
    });

    test('is not called too large if it is no image', () async {
      // Its bytes 12 to 16 look like the size and the depth of a TGA file.
      final Code code = await read(
        'letter.txt',
        'This is a letter to you, not an image.'.codeUnits,
      );
      expect(code.error, contains('Cannot decode image'));
    });

    test('is read from its first page only', () async {
      final Encode qr = _qr('first page');
      final Uint8List page = imglib.encodeTiff(
        imglib.Image.fromBytes(
          width: qr.width!,
          height: qr.height!,
          bytes: Uint8List.fromList(qr.data!).buffer,
          numChannels: 1,
        ),
      );
      // A second page, a copy of the first that says it has 20000 x 20000
      // pixels, in the byte order of the file.
      final Endian order = page[0] == 0x49 ? Endian.little : Endian.big;
      final int start = ByteData.sublistView(page).getUint32(4, order);
      final Uint8List tiff = Uint8List.fromList(<int>[
        ...page,
        ...page.sublist(start),
      ]);
      final ByteData data = ByteData.sublistView(tiff);
      final int tags = data.getUint16(start, order);
      data.setUint32(start + 2 + 12 * tags, page.length, order);
      for (int i = 0; i < tags; i++) {
        final int tag = page.length + 2 + 12 * i;
        // ImageWidth and ImageLength, as 32-bit numbers.
        if (<int>[256, 257].contains(data.getUint16(tag, order))) {
          data
            ..setUint16(tag + 2, 4, order)
            ..setUint32(tag + 8, 20000, order);
        }
      }
      expect(imglib.TiffDecoder().startDecode(tiff)?.numFrames, 2);
      final Code code = await read('pages.tiff', tiff);
      expect(code.text, 'first page', reason: code.error);
    });
  });

  test('the synchronous calls work on other isolates', () async {
    final String? text = await Isolate.run(() {
      final Encode qr = zx.encodeBarcode(
        contents: 'isolate',
        params: EncodeParams(margin: 10),
      );
      return zx
          .readBarcode(
            qr.data!,
            DecodeParams(width: qr.width!, height: qr.height!),
          )
          .text;
    });
    expect(text, 'isolate');
  });

  test('the synchronous calls free their engine memory', () async {
    // 3.x freed its buffers after each call; an engine context kept per
    // isolate would leak one input buffer the size of the image for every
    // short-lived isolate (compute, Isolate.run) these calls run on.
    final int open = await Isolate.run(() {
      final Encode qr = zx.encodeBarcode(
        contents: 'freed',
        params: EncodeParams(margin: 10),
      );
      final DecodeParams params = DecodeParams(
        width: qr.width!,
        height: qr.height!,
      );
      zx
        ..readBarcode(qr.data!, params)
        ..readBarcodes(qr.data!, params)
        // A failing call frees it too.
        ..encodeBarcode(
          contents: 'not digits',
          params: EncodeParams(format: Format.ean13),
        );
      return debugOpenSyncContexts;
    });
    expect(open, 0);
  });

  test('every format 3.x could create is created and read back', () {
    for (final int format in <int>[
      ...CodeFormat.supportedEncodeFormats,
      Format.pdf417,
    ]) {
      final bool linear = (Format.linearCodes & format) != 0;
      final String text = format == Format.pdf417
          ? 'This is a PDF417'
          : format.demoText;
      final Encode encode = zx.encodeBarcode(
        contents: text,
        params: EncodeParams(
          format: format,
          width: 300,
          height: linear ? 100 : 300,
          margin: 20,
          eccLevel: EccLevel.medium,
        ),
      );
      expect(encode.isValid, isTrue, reason: '${format.name}: ${encode.error}');
      final Code code = zx.readBarcode(
        encode.data!,
        DecodeParams(
          format: format,
          width: encode.width!,
          height: encode.height!,
        ),
      );
      expect(code.isValid, isTrue, reason: '${format.name}: ${code.error}');
      expect(code.format, format, reason: format.name);
      if (!linear) {
        expect(code.text, text, reason: format.name);
      } else if ((_retail & format) == 0) {
        // Readers add the check digit some linear formats carry.
        expect(code.text, startsWith(text), reason: format.name);
      }
      // zxing-cpp reports EAN/UPC as EAN-13 digits with the check digit
      // (UPC-E 0123456 reads 0012345000065).
    }
  });

  test('Aztec and PDF417 are created at every 3.x error correction', () async {
    for (final int format in <int>[Format.aztec, Format.pdf417]) {
      for (final EccLevel level in EccLevel.values) {
        final Encode encode = zx.encodeBarcode(
          contents: 'error correction',
          params: EncodeParams(format: format, eccLevel: level),
        );
        expect(encode.isValid, isTrue, reason: '$level: ${encode.error}');
      }
    }
    // EccLevel.low was 25 % for Aztec in 3.x, more than 4.0's low (10 %):
    // a larger symbol for the same text.
    final String text = 'error correction in an Aztec code ' * 6;
    final Encode legacy = zx.encodeBarcode(
      contents: text,
      params: EncodeParams(format: Format.aztec, width: 0, height: 0),
    );
    final BarcodeSymbol least = await const BarcodeWriter(
      BarcodeFormat.aztec,
      errorCorrection: ErrorCorrection.low,
    ).encode(text);
    expect(legacy.width, greaterThan(least.width));
  });

  test('Data Matrix stays square: no DMRE sizes', () {
    final Encode encode = zx.encodeBarcode(
      contents: 'square',
      params: EncodeParams(format: Format.dataMatrix, width: 0, height: 0),
    );
    expect(encode.width, encode.height);
  });

  test('a format 3.x could not create is an invalid result', () {
    final Encode encode = zx.encodeBarcode(
      contents: 'x',
      params: EncodeParams(format: Format.maxiCode),
    );
    expect(encode.isValid, isFalse);
    expect(encode.error, isNotEmpty);
  });
}
