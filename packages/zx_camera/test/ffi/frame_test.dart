@TestOn('vm')
library;

import 'dart:ffi' hide Size;
import 'dart:typed_data';
import 'dart:ui';

import 'package:ffi/ffi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zx_camera/ffi.dart';
import 'package:zx_camera/src/ffi/bindings.g.dart' show zxc_frame;
import 'package:zx_camera/zx_camera.dart';

import '../support/frames.dart';

const _geometry = ZxFrameGeometry(width: 4, height: 2, rotation: 90);

ZxPlane _plane(
  List<int> bytes, {
  int width = 2,
  int height = 1,
  int? bytesPerRow,
  int bytesPerPixel = 1,
}) => ZxPlane(
  bytes: Uint8List.fromList(bytes),
  width: width,
  height: height,
  bytesPerRow: bytesPerRow ?? width * bytesPerPixel,
  bytesPerPixel: bytesPerPixel,
);

final _y = _plane([1, 2, 3, 4, 5, 6, 7, 8], width: 4, height: 2);

ZxFrame _frame(
  ZxPixelFormat format,
  List<ZxPlane> planes, {
  ZxFrameGeometry geometry = _geometry,
}) => ZxFrame(format: format, geometry: geometry, planes: planes);

List<int> _values(ZxPlane plane) => [
  for (var y = 0; y < plane.height; y++)
    for (var x = 0; x < plane.width; x++)
      plane.bytes[y * plane.bytesPerRow + x * plane.bytesPerPixel],
];

void main() {
  group('a frame of your own', () {
    test('has what it was given', () {
      final frame = ZxFrame(
        format: ZxPixelFormat.gray,
        geometry: _geometry,
        planes: [_y],
        colorMatrix: ZxColorMatrix.bt709,
        fullRange: false,
        time: const Duration(microseconds: 1234567),
        sequence: 89,
      );
      expect(frame.format, ZxPixelFormat.gray);
      expect(frame.geometry, _geometry);
      expect((frame.width, frame.height), (4, 2));
      expect(frame.colorMatrix, ZxColorMatrix.bt709);
      expect(frame.fullRange, isFalse);
      expect(frame.time, const Duration(microseconds: 1234567));
      expect(frame.sequence, 89);
      expect(frame.planes, hasLength(1));
      expect(frame.planes.single.bytes, [1, 2, 3, 4, 5, 6, 7, 8]);
      expect(() => frame.planes.add(_y), throwsUnsupportedError);
    });

    test('is a copy', () {
      final bytes = Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8]);
      final frame = _frame(ZxPixelFormat.gray, [
        ZxPlane(bytes: bytes, width: 4, height: 2, bytesPerRow: 4),
      ]);
      bytes.fillRange(0, 8, 0);
      expect(frame.planes.single.bytes, [1, 2, 3, 4, 5, 6, 7, 8]);
    });

    test('in separate planes', () {
      for (final format in [ZxPixelFormat.i420, ZxPixelFormat.yuv420]) {
        final frame = _frame(format, [
          _y,
          _plane([10, 11]),
          _plane([20, 21]),
        ]);
        expect(frame.format, format);
        expect(frame.planes.map(_values), [
          [1, 2, 3, 4, 5, 6, 7, 8],
          [10, 11],
          [20, 21],
        ]);
      }
    });

    test('with gaps between rows and pixels', () {
      final frame = _frame(ZxPixelFormat.yuv420, [
        _plane(
          [1, 2, 3, 4, 99, 99, 5, 6, 7, 8],
          width: 4,
          height: 2,
          bytesPerRow: 6,
        ),
        _plane([10, 99, 99, 11], bytesPerPixel: 3),
        _plane([20, 99, 21, 99, 99], bytesPerPixel: 2),
      ]);
      expect(frame.planes.map(_values), [
        [1, 2, 3, 4, 5, 6, 7, 8],
        [10, 11],
        [20, 21],
      ]);
      expect(frame.planes.map((plane) => plane.bytesPerRow), [6, 6, 4]);
      expect(frame.planes.map((plane) => plane.bytesPerPixel), [1, 3, 2]);
    });

    test('interleaved', () {
      for (final (format, interleaved) in [
        (ZxPixelFormat.nv12, [10, 20, 11, 21]),
        (ZxPixelFormat.nv21, [20, 10, 21, 11]),
      ]) {
        final frame = _frame(format, [
          _y,
          _plane([10, 99, 11], bytesPerPixel: 2),
          _plane([20, 99, 21], bytesPerPixel: 2),
        ]);
        expect(_values(frame.planes[1]), [10, 11], reason: format.name);
        expect(_values(frame.planes[2]), [20, 21], reason: format.name);
        // One byte apart in the same memory.
        final first = format == ZxPixelFormat.nv12 ? 1 : 2;
        expect(
          frame.planes[3 - first].pointer.address,
          frame.planes[first].pointer.address + 1,
        );
        expect(frame.planes[first].pointer.asTypedList(4), interleaved);
      }
    });

    test('in colors', () {
      final frame = _frame(
        ZxPixelFormat.bgra,
        geometry: const ZxFrameGeometry(width: 2, height: 1),
        [
          _plane([1, 2, 3, 4, 5, 6, 7, 8], bytesPerPixel: 4),
        ],
      );
      expect(frame.planes.single.bytes, [1, 2, 3, 4, 5, 6, 7, 8]);
      expect(frame.convert(ZxPixelFormat.rgba).bytes, [
        ...[3, 2, 1, 4],
        ...[7, 6, 5, 8],
      ]);
    });

    test('with odd sides', () {
      final frame = _frame(
        ZxPixelFormat.i420,
        geometry: const ZxFrameGeometry(width: 3, height: 3),
        [
          _plane(List.filled(9, 1), width: 3, height: 3),
          _plane([10, 11, 12, 13], height: 2),
          _plane([20, 21, 22, 23], height: 2),
        ],
      );
      expect(_values(frame.planes[2]), [20, 21, 22, 23]);
    });

    test('is refused if the planes are not those of the format', () {
      void refused(ZxPixelFormat format, List<ZxPlane> planes) => expect(
        () => _frame(format, planes),
        throwsArgumentError,
        reason: format.name,
      );

      final u = _plane([10, 11]);
      refused(ZxPixelFormat.gray, []);
      refused(ZxPixelFormat.gray, [_y, u, u]);
      refused(ZxPixelFormat.i420, [_y]);
      refused(ZxPixelFormat.rgb, [_y]);
      refused(ZxPixelFormat.rgba, [_y]);
      refused(ZxPixelFormat.nv12, [_y, u, u]);
      refused(ZxPixelFormat.i420, [
        _y,
        u,
        _plane([20, 99, 21], bytesPerPixel: 2),
      ]);
      // Sizes.
      refused(ZxPixelFormat.gray, [_plane(List.filled(8, 1), width: 8)]);
      refused(ZxPixelFormat.i420, [_y, _y, _y]);
      // Strides.
      refused(ZxPixelFormat.gray, [
        _plane(List.filled(8, 1), width: 4, height: 2, bytesPerRow: 3),
      ]);
      refused(ZxPixelFormat.yuv420, [
        _y,
        u,
        _plane([20, 21], bytesPerRow: 2, bytesPerPixel: 0),
      ]);
      refused(ZxPixelFormat.nv12, [
        _y,
        _plane([10, 99, 11], bytesPerRow: 4, bytesPerPixel: 2),
        _plane([20, 99, 21], bytesPerRow: 6, bytesPerPixel: 2),
      ]);
      // The last pixel of a row would reach into the next one.
      refused(ZxPixelFormat.rgba, [
        _plane(
          List.filled(32, 1),
          width: 4,
          height: 2,
          bytesPerRow: 15,
          bytesPerPixel: 4,
        ),
      ]);
      // Lengths.
      refused(ZxPixelFormat.gray, [
        _plane(List.filled(7, 1), width: 4, height: 2),
      ]);
      refused(ZxPixelFormat.rgba, [
        _plane(List.filled(31, 1), width: 4, height: 2, bytesPerPixel: 4),
      ]);
    });

    test('may end with its last pixel', () {
      final frame = _frame(ZxPixelFormat.gray, [
        _plane(
          [1, 2, 3, 4, 99, 99, 5, 6, 7, 8],
          width: 4,
          height: 2,
          bytesPerRow: 6,
        ),
      ]);
      expect(frame.planes.single.bytes, hasLength(10));
    });

    test('is too large', () {
      const geometry = ZxFrameGeometry(width: 16385, height: 1);
      expect(
        () => _frame(ZxPixelFormat.gray, geometry: geometry, [
          _plane(List.filled(16385, 0), width: 16385),
        ]),
        throwsArgumentError,
      );
    });

    test('is the whole of it', () {
      expect(
        () => _frame(
          ZxPixelFormat.gray,
          geometry: const ZxFrameGeometry(
            width: 4,
            height: 2,
            region: Rect.fromLTRB(0, 0, 0.5, 1),
          ),
          [_y],
        ),
        throwsArgumentError,
      );
    });

    test('lives as long as its bytes', () {
      final kept = [
        for (var i = 0; i < 50; i++)
          grayFrame(
            i,
            width: 512,
            height: 512,
          ).crop(const Rect.fromLTWH(0, 0, 256, 256)).planes.single.bytes,
      ];
      // Makes garbage, so that it is collected.
      for (var i = 0; i < 200; i++) {
        Uint8List(1 << 20)[i] = 1;
        grayFrame(255, width: 512, height: 512);
      }
      for (final (i, bytes) in kept.indexed) {
        expect((bytes.first, bytes.last), (i, i));
      }
    });
  });

  group('crop', () {
    test('shows the part', () {
      final frame = patternFrame(rotation: 90, mirrored: true);
      final part = frame.crop(const Rect.fromLTWH(4, 2, 6, 4));
      expect((part.width, part.height), (6, 4));
      expect(
        part.geometry,
        frame.geometry.cropped(const Rect.fromLTWH(4, 2, 6, 4)),
      );
      expect(
        part.geometry.region,
        const Rect.fromLTRB(0.25, 0.25, 0.625, 0.75),
      );
      expect(part.format, frame.format);
      expect(part.time, frame.time);
      expect(part.sequence, frame.sequence);
      expect(_values(part.planes.single), [
        for (var y = 2; y < 6; y++)
          for (var x = 4; x < 10; x++) 16 * y + x,
      ]);
      // The same memory.
      expect(
        part.planes.single.pointer.address,
        frame.planes.single.pointer.address + 2 * 16 + 4,
      );
    });

    test('of a part', () {
      final part = patternFrame()
          .crop(const Rect.fromLTWH(4, 2, 8, 6))
          .crop(const Rect.fromLTWH(2, 2, 4, 2));
      expect(_values(part.planes.single), [
        ...[16 * 4 + 6, 16 * 4 + 7, 16 * 4 + 8, 16 * 4 + 9],
        ...[16 * 5 + 6, 16 * 5 + 7, 16 * 5 + 8, 16 * 5 + 9],
      ]);
      expect(
        part.geometry.region,
        const Rect.fromLTRB(6 / 16, 4 / 8, 10 / 16, 6 / 8),
      );
    });

    test('grows to even pixels, inside of the frame', () {
      final frame = patternFrame();
      expect(
        frame.crop(const Rect.fromLTRB(1, 1, 2.5, 3)).geometry.size,
        const Size(4, 4),
      );
      final all = frame.crop(const Rect.fromLTRB(-9, -9, 99, 99));
      expect(all.geometry, frame.geometry);
    });

    test('of all planes', () {
      final frame = _frame(ZxPixelFormat.nv12, [
        _y,
        _plane([10, 99, 11], bytesPerPixel: 2),
        _plane([20, 99, 21], bytesPerPixel: 2),
      ]);
      final part = frame.crop(const Rect.fromLTWH(2, 0, 2, 2));
      expect(part.planes.map(_values), [
        [3, 4, 7, 8],
        [11],
        [21],
      ]);
    });

    test('outside of the frame', () {
      expect(
        () => patternFrame().crop(const Rect.fromLTWH(16, 0, 2, 2)),
        throwsArgumentError,
      );
      expect(() => patternFrame().crop(Rect.zero), throwsArgumentError);
    });
  });

  test('the pointer of a part is valid as long as the frame', () async {
    final frame = patternFrame();
    final pointer = frame
        .crop(const Rect.fromLTWH(0, 0, 8, 4))
        .pointer
        .cast<zxc_frame>();
    // Makes garbage, so that what nobody needs is collected, and its memory
    // written.
    for (var i = 0; i < 200; i++) {
      Uint8List(1 << 20)[i] = 1;
    }
    await Future<void>.delayed(const Duration(milliseconds: 10));
    final size = sizeOf<zxc_frame>();
    final blocks = [
      for (var i = 0; i < 1000; i++)
        calloc<Uint8>(size)..asTypedList(size).fillRange(0, size, 0xAA),
    ];
    expect((pointer.ref.width, pointer.ref.height), (8, 4));
    blocks.forEach(calloc.free);
    expect(frame.width, 16);
  });

  group('convert', () {
    test('copies', () {
      final frame = patternFrame();
      final image = frame.convert(ZxPixelFormat.gray);
      expect(image.format, ZxPixelFormat.gray);
      expect(image.geometry, frame.geometry);
      expect(image.bytes, frame.planes.single.bytes);
      expect(image.bytesPerRow, 16);
      expect(image.time, frame.time);
      expect(image.sequence, frame.sequence);
    });

    test('only a part, turned and scaled', () {
      final frame = patternFrame(rotation: 90);
      final part = frame.crop(const Rect.fromLTWH(4, 2, 8, 4));
      final image = part.convert(ZxPixelFormat.rgb, width: 2, upright: true);
      expect((image.width, image.height), (2, 4));
      expect(image.bytesPerRow, 6);
      expect(image.bytes, hasLength(24));
      expect(image.geometry.rotation, 0);
      // The top left of the image is the bottom left of the part.
      const place = Offset(0, 0);
      expect(
        image.geometry.toPicture(place),
        within(
          distance: 1e-9,
          from: part.geometry.toPicture(const Offset(0, 4)),
        ),
      );
      // Pixels (4..5, 4..5) on average.
      expect(image.bytes.first, closeTo(16 * 4.5 + 4.5, 1));
    });

    test('tells the range of YUV', () {
      ZxFrame frame({required bool fullRange}) => ZxFrame(
        format: ZxPixelFormat.i420,
        geometry: _geometry,
        planes: [
          _y,
          _plane([10, 11]),
          _plane([20, 21]),
        ],
        colorMatrix: ZxColorMatrix.bt2020,
        fullRange: fullRange,
      );
      for (final fullRange in [false, true]) {
        final image = frame(fullRange: fullRange).convert(ZxPixelFormat.nv12);
        expect(image.fullRange, fullRange);
        expect(image.colorMatrix, ZxColorMatrix.bt2020);
        expect(image.bytes, [1, 2, 3, 4, 5, 6, 7, 8, 10, 20, 11, 21]);
        // Colors have the full range, whatever the YUV they are made of.
        final colors = frame(fullRange: fullRange).convert(ZxPixelFormat.rgba);
        expect(colors.fullRange, isTrue);
      }
    });

    test('is refused', () {
      final frame = patternFrame();
      expect(() => frame.convert(ZxPixelFormat.yuv420), throwsArgumentError);
      for (final side in [0, -1, 16385]) {
        expect(
          () => frame.convert(ZxPixelFormat.gray, width: side),
          throwsA(isA<RangeError>()),
        );
        expect(
          () => frame.convert(ZxPixelFormat.gray, height: side),
          throwsA(isA<RangeError>()),
        );
      }
      // The width that goes with it is too large.
      expect(
        () => frame.convert(ZxPixelFormat.gray, height: 10000),
        throwsArgumentError,
      );
    });
  });

  test('pointers', () {
    final frame = patternFrame();
    final native = frame.pointer.cast<zxc_frame>().ref;
    expect(native.width, 16);
    expect(native.sequence, 5);
    expect(native.planes[0].data, frame.planes.single.pointer);
    expect(frame.planes.single.pointer[17], 17);
    expect(() => _y.pointer, throwsStateError);
  });
}
