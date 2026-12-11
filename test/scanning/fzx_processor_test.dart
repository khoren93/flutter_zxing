// The engine's zx_camera processor (native/fzx_camera.cpp) on the host, called
// the way zx_camera calls it: frames of every format and turn, messages, and
// what it sends back.
@Tags(<String>['native'])
library;

import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:ffi/ffi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/flutter_zxing.dart';
import 'package:flutter_zxing/src/engine/engine.dart';
import 'package:flutter_zxing/src/engine/engine_protocol.dart';
import 'package:flutter_zxing/src/engine/fzx_bindings.dart';
import 'package:flutter_zxing/src/scanning/camera/frame_colors.dart';
import 'package:flutter_zxing/src/scanning/camera/fzx_processor.dart';
import 'package:flutter_zxing/src/scanning/snapshot.dart';
import 'package:image/image.dart' as img;

// The structs of native/zxc_processor.h.

final class _Plane extends Struct {
  external Pointer<Uint8> data;
  @Int32()
  external int width;
  @Int32()
  external int height;
  @Int32()
  external int rowStride;
  @Int32()
  external int pixelStride;
}

final class _Frame extends Struct {
  @Uint32()
  external int structSize;
  @Int32()
  external int format;
  @Int32()
  external int width;
  @Int32()
  external int height;
  @Int32()
  external int cropX;
  @Int32()
  external int cropY;
  @Int32()
  external int rotation;
  @Int32()
  external int mirrored;
  @Int32()
  external int colorMatrix;
  @Int32()
  external int fullRange;
  @Int64()
  external int timeNs;
  @Uint64()
  external int sequence;
  external Pointer<Void> nativeBuffer;
  @Int32()
  external int planeCount;
  @Int32()
  external int reserved;
  @Array<_Plane>(3)
  external Array<_Plane> planes;
}

typedef _Emit = Void Function(Pointer<_Context>, Pointer<Uint8>, Size);
typedef _Fail = Void Function(Pointer<_Context>, Pointer<Utf8>);

final class _Context extends Struct {
  @Uint32()
  external int structSize;
  @Uint32()
  external int reserved;
  external Pointer<NativeFunction<_Emit>> emit;
  external Pointer<NativeFunction<_Fail>> fail;
}

typedef _ProcessC =
    Void Function(Pointer<Void>, Pointer<_Frame>, Pointer<_Context>);
typedef _MessageC =
    Void Function(Pointer<Void>, Pointer<Uint8>, Size, Pointer<_Context>);

final class _Processor extends Struct {
  @Uint32()
  external int abiVersion;
  @Uint32()
  external int structSize;
  external Pointer<NativeFunction<Void Function(Pointer<Void>)>> destroy;
  external Pointer<NativeFunction<_ProcessC>> process;
  external Pointer<NativeFunction<_MessageC>> message;
}

// ZXC_FORMAT_*.
const int _gray = 1, _yuv420 = 2, _nv12 = 3, _nv21 = 4, _i420 = 5;
const int _rgba = 6, _bgra = 7;
const Map<int, String> _formatNames = <int, String>{
  _gray: 'GRAY',
  _yuv420: 'YUV420',
  _nv12: 'NV12',
  _nv21: 'NV21',
  _i420: 'I420',
  _rgba: 'RGBA',
  _bgra: 'BGRA',
};

/// The processor, called as zx_camera calls it, with what it sends.
final class _Camera {
  _Camera() : _self = fzxCameraCreate().cast() {
    _context.ref
      ..structSize = sizeOf<_Context>()
      ..emit = _emit.nativeFunction
      ..fail = _fail.nativeFunction;
    final _Processor p = _self.cast<_Processor>().ref;
    _process = p.process.asFunction();
    _message = p.message.asFunction();
  }

  final Pointer<Void> _self;
  final Pointer<_Context> _context = calloc<_Context>();
  late final void Function(Pointer<Void>, Pointer<_Frame>, Pointer<_Context>)
  _process;
  late final void Function(
    Pointer<Void>,
    Pointer<Uint8>,
    int,
    Pointer<_Context>,
  )
  _message;
  late final NativeCallable<_Emit> _emit = NativeCallable<_Emit>.isolateLocal(
    (Pointer<_Context> _, Pointer<Uint8> data, int size) =>
        results.add(Uint8List.fromList(data.asTypedList(size))),
  );
  late final NativeCallable<_Fail> _fail = NativeCallable<_Fail>.isolateLocal(
    (Pointer<_Context> _, Pointer<Utf8> message) =>
        errors.add(message.toDartString()),
  );

  final List<Uint8List> results = <Uint8List>[];
  final List<String> errors = <String>[];

  _Processor get processor => _self.cast<_Processor>().ref;

  void process(_TestFrame frame) => _process(_self, frame.pointer, _context);

  void send(Uint8List message) {
    final Pointer<Uint8> data = malloc<Uint8>(message.length);
    data.asTypedList(message.length).setAll(0, message);
    _message(_self, data, message.length, _context);
    malloc.free(data);
  }

  /// Processes [frame] and returns the one result it sent, or `null`.
  FzxCameraResult? read(_TestFrame frame) {
    results.clear();
    process(frame);
    expect(errors, isEmpty);
    expect(results.length, lessThanOrEqualTo(1));
    return results.isEmpty ? null : decodeFzxCameraResult(results.single);
  }

  void dispose() {
    processor.destroy.asFunction<void Function(Pointer<Void>)>()(_self);
    _emit.close();
    _fail.close();
    calloc.free(_context);
  }
}

/// A frame in native memory: [gray] laid out as [format], with padding at
/// the end of the rows.
final class _TestFrame {
  _TestFrame(
    Uint8List gray,
    this.width,
    this.height, {
    int format = _gray,
    int rotation = 0,
    bool mirrored = false,
    int sequence = 0,
    bool gappy = false,
  }) {
    final int cw = (width + 1) ~/ 2, ch = (height + 1) ~/ 2;
    final bool rgb = format == _rgba || format == _bgra;
    // Y with a byte of something else after each pixel: copied by the
    // processor before reading.
    final int yStep = rgb ? 4 : (gappy ? 2 : 1);
    final int yStride = width * yStep + 12;
    final int ySize = yStride * height;
    final int cSize = format == _nv12 || format == _nv21
        ? (cw * 2 + 6) * ch
        : (cw + 6) * ch * 2;
    final int size = ySize + cSize;
    _bytes = malloc<Uint8>(size);
    final Uint8List all = _bytes.asTypedList(size)..fillRange(0, size, 128);
    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final int g = gray[y * width + x];
        final int at = y * yStride + x * yStep;
        if (rgb) {
          // A shade the luma of RGB maps back to g, tinted to tell red from
          // blue: (77 r + 150 g + 29 b) >> 8 of r = g + 2, b = g - 4 is g
          // for every g that leaves room.
          final int r = math.min(255, g + 2), b = math.max(0, g - 4);
          all[at] = format == _bgra ? b : r;
          all[at + 1] = g;
          all[at + 2] = format == _bgra ? r : b;
          all[at + 3] = 255;
        } else {
          all[at] = g;
          if (gappy) {
            all[at + 1] = 0;
          }
        }
      }
    }
    pointer = calloc<_Frame>();
    final _Frame f = pointer.ref
      ..structSize = sizeOf<_Frame>()
      ..format = format
      ..width = width
      ..height = height
      ..rotation = rotation
      ..mirrored = mirrored ? 1 : 0
      ..colorMatrix = 1
      ..fullRange = 1
      ..timeNs = 1000 + sequence
      ..sequence = sequence
      ..planeCount = rgb || format == _gray ? 1 : 3;
    void plane(int i, Pointer<Uint8> data, int w, int h, int row, int step) {
      f.planes[i]
        ..data = data
        ..width = w
        ..height = h
        ..rowStride = row
        ..pixelStride = step;
    }

    plane(0, _bytes, width, height, yStride, yStep);
    final Pointer<Uint8> c = _bytes + ySize;
    switch (format) {
      case _nv12:
        plane(1, c, cw, ch, cw * 2 + 6, 2);
        plane(2, c + 1, cw, ch, cw * 2 + 6, 2);
      case _nv21:
        plane(1, c + 1, cw, ch, cw * 2 + 6, 2);
        plane(2, c, cw, ch, cw * 2 + 6, 2);
      case _yuv420 || _i420:
        plane(1, c, cw, ch, cw + 6, 1);
        plane(2, c + (cw + 6) * ch, cw, ch, cw + 6, 1);
    }
  }

  final int width;
  final int height;
  late final Pointer<Uint8> _bytes;
  late final Pointer<_Frame> pointer;

  /// Plane 0 as fzx_read takes it.
  (Pointer<Uint8>, int, int, int) get pixels {
    final _Plane p = pointer.ref.planes[0];
    final bool rgb = pointer.ref.format == _rgba || pointer.ref.format == _bgra;
    return (
      p.data,
      p.rowStride * (height - 1) + width * (rgb ? 4 : 1),
      p.rowStride,
      switch (pointer.ref.format) {
        _rgba => 2,
        _bgra => 3,
        _ => 0,
      },
    );
  }

  void dispose() {
    malloc.free(_bytes);
    calloc.free(pointer);
  }
}

/// What fzx_read finds in [frame] in [crop] (the whole of it if null): the
/// "barcodes" buffer, or `null` if nothing.
Uint8List? _direct(
  _TestFrame frame, {
  EngineReadOptions options = const EngineReadOptions(),
  (int, int, int, int)? crop,
}) {
  final Pointer<FzxContext> ctx = fzxNew();
  final Pointer<Char> formats = options.formats.toNativeUtf8().cast();
  try {
    final (Pointer<Uint8> data, int size, int stride, int layout) =
        frame.pixels;
    final (int, int, int, int) c = crop ?? (0, 0, frame.width, frame.height);
    final int found = fzxRead(
      ctx,
      data,
      size,
      frame.width,
      frame.height,
      stride,
      layout,
      c.$1,
      c.$2,
      c.$3,
      c.$4,
      formats,
      options.flags,
      options.binarizer,
      options.maxSymbols,
      options.minLineCount,
      options.characterSet,
    );
    expect(found, greaterThanOrEqualTo(0));
    return found == 0
        ? null
        : Uint8List.fromList(fzxResult(ctx).asTypedList(fzxResultSize(ctx)));
  } finally {
    malloc.free(formats);
    fzxFree(ctx);
  }
}

/// The "barcodes" buffer of a result, as the processor sent it.
Uint8List? _barcodesOf(Uint8List result) {
  final ByteData b = ByteData.sublistView(result);
  if (b.getUint32(4, Endian.little) & 1 == 0) {
    return null;
  }
  const int at = 60;
  final int size = b.getUint32(at, Endian.little);
  return Uint8List.sublistView(result, at + 4, at + 4 + size);
}

/// Gray pixels of an image file.
(Uint8List, int, int) _grayOf(Uint8List file) {
  final img.Image image = img.decodeImage(file)!;
  final img.Image gray = image.convert(numChannels: 1);
  final Uint8List bytes = Uint8List(gray.width * gray.height);
  int at = 0;
  for (final img.Pixel p in gray) {
    bytes[at++] = p.r.toInt();
  }
  return (bytes, gray.width, gray.height);
}

/// A canvas of [width] × [height] with QR codes of [texts] whose top left
/// modules are at [at], [scale] pixels each.
Future<Uint8List> _codes(
  int width,
  int height,
  List<(String, int, int)> codes, {
  int scale = 4,
}) async {
  final Uint8List gray = Uint8List(width * height)
    ..fillRange(0, width * height, 255);
  for (final (String text, int left, int top) in codes) {
    final EngineSymbol qr = await BarcodeEngine.shared.write(
      utf8.encode(text),
      binary: false,
      format: 'QRCode',
      options: '',
    );
    for (int y = 0; y < qr.height * scale; y++) {
      for (int x = 0; x < qr.width * scale; x++) {
        if (qr.modules[(y ~/ scale) * qr.width + x ~/ scale] != 0) {
          gray[(top + y) * width + left + x] = 0;
        }
      }
    }
  }
  return gray;
}

const String _fixtures = 'build/fixtures/corpus';
const String _samples = 'third_party/zxing-cpp/test/samples';

void main() {
  late _Camera camera;
  setUp(() => camera = _Camera());
  tearDown(() => camera.dispose());

  test('is built for the ABI of its copy of zxc_processor.h', () {
    expect(fzxCameraAbiVersion(), zxcAbiVersion);
    expect(camera.processor.abiVersion, zxcAbiVersion);
    expect(camera.processor.structSize, sizeOf<_Processor>());
    expect(() => checkFzxCameraAbi(fzxCameraAbiVersion()), returnsNormally);
    expect(() => checkFzxCameraAbi(2), throwsStateError);
  });

  test('the copy of zxc_processor.h is that of zx_camera', () {
    expect(
      File('native/zxc_processor.h').readAsStringSync(),
      File('packages/zx_camera/src/include/zxc_processor.h').readAsStringSync(),
    );
  });

  test('reads the corpus as fzx_read does', () {
    final Directory dir = Directory(_fixtures);
    final List<File> files =
        (dir.existsSync() ? dir : Directory(_samples))
            .listSync(recursive: true)
            .whereType<File>()
            .where(
              (File f) =>
                  <String>['.png', '.jpg', '.webp'].any(f.path.endsWith),
            )
            .toList()
          ..sort((File a, File b) => a.path.compareTo(b.path));
    expect(files, hasLength(greaterThan(500)));
    camera.send(fzxCameraSettings(const EngineReadOptions(), samples: true));
    int found = 0;
    for (int i = 0; i < files.length; i++) {
      final (Uint8List gray, int w, int h) = _grayOf(
        files[i].readAsBytesSync(),
      );
      // All formats and turns on every 25th, plain frames on the rest.
      final List<(int, int, bool)> kinds = i % 25 == 0
          ? <(int, int, bool)>[
              for (final int format in _formatNames.keys)
                for (final int rotation in <int>[0, 90, 180, 270])
                  for (final bool mirrored in <bool>[false, true])
                    (format, rotation, mirrored),
            ]
          : <(int, int, bool)>[(_gray, 0, false)];
      for (final (int format, int rotation, bool mirrored) in kinds) {
        final _TestFrame frame = _TestFrame(
          gray,
          w,
          h,
          format: format,
          rotation: rotation,
          mirrored: mirrored,
        );
        try {
          camera.results.clear();
          camera.process(frame);
          expect(camera.errors, isEmpty);
          final Uint8List? expected = _direct(frame);
          expect(
            _barcodesOf(camera.results.single),
            expected,
            reason:
                '${files[i].path} ${_formatNames[format]} $rotation° '
                '${mirrored ? 'mirrored' : ''}',
          );
          if (expected != null) {
            found++;
          }
        } finally {
          frame.dispose();
        }
      }
    }
    expect(found, greaterThan(files.length ~/ 2));
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('a frame whose brightness has gaps reads as without them', () async {
    final Uint8List gray = await _codes(200, 160, <(String, int, int)>[
      ('gaps', 30, 30),
    ]);
    final _TestFrame plain = _TestFrame(gray, 200, 160);
    final _TestFrame gappy = _TestFrame(
      gray,
      200,
      160,
      format: _yuv420,
      gappy: true,
    );
    final FzxCameraResult? result = camera.read(gappy);
    expect(result!.barcodes!.barcodes.single.text, 'gaps');
    expect(_barcodesOf(camera.results.single), _direct(plain));
    plain.dispose();
    gappy.dispose();
  });

  test('reads only the window, whichever way the frame turns', () async {
    // A code in each half of the frame: across it for frames turned upright,
    // along it for the others.
    final Uint8List across = await _codes(480, 200, <(String, int, int)>[
      ('first', 40, 40),
      ('second', 300, 40),
    ]);
    final Uint8List along = await _codes(200, 480, <(String, int, int)>[
      ('first', 40, 40),
      ('second', 40, 300),
    ]);
    // The left half of the picture.
    camera.send(
      fzxCameraSettings(
        const EngineReadOptions(),
        window: const Rect.fromLTRB(0, 0, 0.5, 1),
      ),
    );
    // Which code the left half of the picture holds.
    const Map<(int, bool), String> left = <(int, bool), String>{
      (0, false): 'first',
      (0, true): 'second',
      (180, false): 'second',
      (180, true): 'first',
      (90, false): 'second',
      (90, true): 'first',
      (270, false): 'first',
      (270, true): 'second',
    };
    for (final MapEntry<(int, bool), String> e in left.entries) {
      final (int rotation, bool mirrored) = e.key;
      final bool upright = rotation % 180 == 0;
      final _TestFrame frame = _TestFrame(
        upright ? across : along,
        upright ? 480 : 200,
        upright ? 200 : 480,
        rotation: rotation,
        mirrored: mirrored,
        sequence: rotation + (mirrored ? 1 : 0),
      );
      final FzxCameraResult result = camera.read(frame)!;
      expect(result.barcodes!.barcodes.map((Barcode b) => b.text), <String>[
        e.value,
      ], reason: '$rotation° ${mirrored ? 'mirrored' : ''}');
      // The window is half the frame, and the positions are in its pixels.
      expect(result.window!.width * result.window!.height, 480 * 200 / 2);
      final Rect code = result.barcodes!.barcodes.single.position.bounds;
      expect(result.window!.contains(code.center), isTrue);
      expect(result.rotation, rotation);
      expect(result.mirrored, mirrored);
      expect(result.width, frame.width);
      expect(result.sequence, frame.pointer.ref.sequence);
      expect(result.timeNs, frame.pointer.ref.timeNs);
      // Another result for the empty frame after it, below.
      frame.dispose();
      camera.read(_blank(frame.width, frame.height));
    }
  });

  test('wakes Dart with finds, and once when they are gone', () async {
    final Uint8List gray = await _codes(200, 160, <(String, int, int)>[
      ('here', 30, 30),
    ]);
    final _TestFrame code = _TestFrame(gray, 200, 160);
    final _TestFrame blank = _blank(200, 160);
    expect(camera.read(blank), isNull);
    expect(camera.read(code)!.barcodes!.barcodes.single.text, 'here');
    expect(camera.read(code)!.barcodes, isNotNull);
    final FzxCameraResult gone = camera.read(blank)!;
    expect(gone.barcodes, isNull);
    expect(gone.cut, isNull);
    expect(gone.readMicros, isNotNull);
    expect(camera.read(blank), isNull);
    expect(camera.read(blank), isNull);

    // Samples: every frame.
    camera.send(fzxCameraSettings(const EngineReadOptions(), samples: true));
    final FzxCameraResult sample = camera.read(blank)!;
    expect(sample.barcodes, isNull);
    expect(sample.readMicros, greaterThanOrEqualTo(0));
    expect(sample.window, const Rect.fromLTWH(0, 0, 200, 160));
    code.dispose();
    blank.dispose();
  });

  test('once: waits after a find until "go on"', () async {
    final Uint8List gray = await _codes(200, 160, <(String, int, int)>[
      ('once', 30, 30),
    ]);
    final _TestFrame code = _TestFrame(gray, 200, 160, format: _nv12);
    camera.send(fzxCameraSettings(const EngineReadOptions(), once: true));
    final FzxCameraResult found = camera.read(code)!;
    expect(found.barcodes!.barcodes.single.text, 'once');
    // A find in once mode brings its colors, for the still picture.
    expect(found.colors, isNotNull);
    expect(camera.read(code), isNull);
    expect(camera.read(code), isNull);
    camera.send(fzxCameraGoOn());
    expect(camera.read(code)!.barcodes, isNotNull);
    expect(camera.read(code), isNull);
    // Settings without once read again.
    camera.send(fzxCameraSettings(const EngineReadOptions()));
    expect(camera.read(code)!.barcodes, isNotNull);
    // Samples while waiting: every frame, not read.
    camera.send(
      fzxCameraSettings(const EngineReadOptions(), once: true, samples: true),
    );
    expect(camera.read(code)!.barcodes, isNotNull);
    final FzxCameraResult idle = camera.read(code)!;
    expect(idle.barcodes, isNull);
    expect(idle.readMicros, isNull);
    code.dispose();
  });

  test('reads only the formats asked for', () async {
    final Uint8List gray = await _codes(200, 160, <(String, int, int)>[
      ('qr', 30, 30),
    ]);
    final _TestFrame code = _TestFrame(gray, 200, 160);
    camera.send(
      fzxCameraSettings(
        EngineReadOptions.from(const <BarcodeFormat>{
          BarcodeFormat.dataMatrix,
        }, const ReaderOptions()),
      ),
    );
    expect(camera.read(code), isNull);
    camera.send(
      fzxCameraSettings(
        EngineReadOptions.from(const <BarcodeFormat>{
          BarcodeFormat.qrCode,
        }, const ReaderOptions()),
      ),
    );
    expect(camera.read(code)!.barcodes!.barcodes.single.text, 'qr');
    code.dispose();
  });

  test('pixels: every frame read brings the brightness of its window', () {
    final math.Random random = math.Random(11);
    final Uint8List gray = Uint8List.fromList(
      List<int>.generate(300 * 200, (_) => random.nextInt(256)),
    );
    camera.send(
      fzxCameraSettings(
        const EngineReadOptions(),
        window: const Rect.fromLTRB(0.25, 0.5, 0.75, 1),
        pixels: true,
      ),
    );
    for (final int format in _formatNames.keys) {
      final _TestFrame frame = _TestFrame(gray, 300, 200, format: format);
      final FzxCameraResult result = camera.read(frame)!;
      // The middle of the lower half, on even pixels.
      final Rect window = result.window!;
      expect(window.left, inInclusiveRange(74, 75));
      expect(window.top, 100);
      expect(window.right, inInclusiveRange(225, 226));
      expect(window.bottom, 200);
      final FrameCut pixels = result.pixels!;
      final int left = window.left.toInt();
      final int width = window.width.toInt();
      expect((pixels.width, pixels.height), (width, 100));
      expect((pixels.origin.dx, pixels.origin.dy), (window.left, 100.0));
      for (final (int x, int y) in <(int, int)>[
        (0, 0),
        (width - 1, 99),
        (61, 37),
      ]) {
        final int want = gray[(100 + y) * 300 + left + x];
        // RGBA and BGRA give the brightness of gray pixels back exactly.
        expect(pixels.gray[y * width + x], closeTo(want, 1), reason: '$format');
      }
      frame.dispose();
    }
    // Without it, a frame without codes sends nothing.
    camera.send(fzxCameraSettings(const EngineReadOptions()));
    final _TestFrame frame = _TestFrame(gray, 300, 200);
    expect(camera.read(frame), isNull);
    frame.dispose();
  });

  test('colors: of the next frame, at most 1280 pixels long', () async {
    final math.Random random = math.Random(7);
    for (final int format in _formatNames.keys) {
      final Uint8List gray = Uint8List.fromList(
        List<int>.generate(2000 * 1100, (_) => random.nextInt(256)),
      );
      final _TestFrame frame = _TestFrame(gray, 2000, 1100, format: format);
      expect(camera.read(frame), isNull);
      camera.send(fzxCameraColors());
      final FzxCameraResult result = camera.read(frame)!;
      final FrameColors colors = result.colors!;
      // Every second pixel: 1000 × 550.
      expect((colors.width, colors.height), (1000, 550));
      expect(colors.bytes[0], _pixel0(gray, format));
      const int x = 333, y = 271;
      final int g = gray[(y * 2) * 2000 + x * 2];
      switch (format) {
        case _rgba || _bgra:
          expect(colors.bytes[(y * 1000 + x) * 4 + 1], g);
        default:
          expect(colors.bytes[y * 1000 + x], g);
      }
      if (format != _gray && format != _rgba && format != _bgra) {
        expect(colors.u!.length, 500 * 275);
        expect(colors.u!.every((int v) => v == 128), isTrue);
        expect(colors.limitedRange, isFalse);
      }
      expect(camera.read(frame), isNull);
      frame.dispose();
    }
  });

  test(
    'a frame the engine fails on is skipped, three in a row stop it',
    () async {
      final Uint8List gray = await _codes(200, 160, <(String, int, int)>[
        ('qr', 30, 30),
      ]);
      final _TestFrame code = _TestFrame(gray, 200, 160);
      // Settings whose formats the engine refuses: every read fails.
      final Uint8List good = fzxCameraSettings(
        EngineReadOptions.from(null, const ReaderOptions()),
      );
      final Uint8List bad = Uint8List.fromList(<int>[
        ...good.sublist(0, good.length - 4),
        ...(ByteData(4)..setUint32(0, 5, Endian.little)).buffer.asUint8List(),
        ...'bogus'.codeUnits,
      ]);
      void process() {
        camera.results.clear();
        camera.process(code);
      }

      camera.send(bad);
      process();
      process();
      expect(camera.errors, isEmpty);
      expect(camera.results, isEmpty);
      camera.send(good);
      expect(camera.read(code)!.barcodes!.barcodes.single.text, 'qr');
      camera.send(bad);
      process();
      process();
      expect(camera.errors, isEmpty);
      process();
      expect(camera.errors, hasLength(1));
      code.dispose();
    },
  );

  test('a message it does not know is reported', () {
    camera.send(Uint8List.fromList(<int>[1, 0, 0, 0, 9, 0, 0, 0]));
    camera.send(Uint8List.fromList(<int>[2, 0, 0, 0, 1, 0, 0, 0]));
    camera.send(Uint8List.fromList(<int>[1, 0, 0, 0, 1, 0, 0]));
    expect(camera.errors, hasLength(3));
    expect(camera.errors.first, contains('unknown kind'));
    expect(camera.errors[1], contains('version 2'));
    expect(camera.errors[2], contains('cut short'));
  });

  test('cuts out what cutArea of Dart cuts', () async {
    // Codes near the edges and in the middle, matrix and linear.
    final Uint8List gray = await _codes(400, 300, <(String, int, int)>[
      ('corner', 2, 2),
      ('middle', 200, 150),
    ]);
    final _TestFrame frame = _TestFrame(gray, 400, 300, format: _i420);
    final FzxCameraResult result = camera.read(frame)!;
    final List<Barcode> codes = result.barcodes!.barcodes;
    expect(codes, hasLength(2));
    final Rect area = cutArea(<BarcodePosition>[
      for (final Barcode b in codes) b.position,
    ], const Rect.fromLTWH(0, 0, 400, 300))!;
    final FrameCut cut = result.cut!;
    expect(
      Rect.fromLTWH(
        cut.origin.dx,
        cut.origin.dy,
        cut.width.toDouble(),
        cut.height.toDouble(),
      ),
      area,
    );
    expect(cut.gray[0], gray[area.top.toInt() * 400 + area.left.toInt()]);
    frame.dispose();
  });

  test('a linear code is cut out as cutArea of Dart cuts it', () {
    final File sample = File('$_samples/ean13-1/01.webp');
    final (Uint8List gray, int w, int h) = _grayOf(sample.readAsBytesSync());
    final _TestFrame frame = _TestFrame(gray, w, h, format: _bgra);
    final FzxCameraResult result = camera.read(frame)!;
    final Barcode code = result.barcodes!.barcodes.first;
    expect(code.format.isLinear, isTrue);
    final Rect area = cutArea(
      <BarcodePosition>[code.position],
      Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      linear: <bool>[true],
    )!;
    expect(result.cut!.origin, area.topLeft);
    expect(result.cut!.width, area.width);
    expect(result.cut!.height, area.height);
    frame.dispose();
  });
}

_TestFrame _blank(int width, int height) => _TestFrame(
  Uint8List(width * height)..fillRange(0, width * height, 255),
  width,
  height,
);

int _pixel0(Uint8List gray, int format) => switch (format) {
  _rgba => math.min(255, gray[0] + 2),
  _bgra => math.max(0, gray[0] - 4),
  _ => gray[0],
};
