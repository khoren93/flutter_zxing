import 'dart:ffi';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zx_camera_example/src/native/works_native.dart';
import 'package:zx_camera_example/src/web/dart_works.dart';
import 'package:zx_camera_example/src/works.dart';

void main() {
  late CopyingWorker worker;
  setUp(() => worker = CopyingWorker());
  tearDown(() => worker.dispose());

  /// A [width] × [height] picture, every Y [y], with rows [stride] long.
  double run(
    Work work, {
    int y = 102,
    int width = 16,
    int height = 8,
    int stride = 20,
    int u = 128,
    int v = 128,
  }) {
    final yPlane = worker.copy(
      0,
      Uint8List(stride * height)..fillRange(0, stride * height, y),
    );
    final uPlane = worker.copy(
      1,
      Uint8List(stride * height ~/ 2)..fillRange(0, stride * height ~/ 2, u),
    );
    final vPlane = worker.copy(
      2,
      Uint8List(stride * height ~/ 2)..fillRange(0, stride * height ~/ 2, v),
    );
    return worker.run(
      work,
      y: yPlane,
      u: uPlane,
      v: vPlane,
      width: width,
      height: height,
      yStride: stride,
      uvStride: stride,
      uvStep: 2,
    );
  }

  test('brightness reads every pixel of Y', () {
    expect(run(Work.brightness), closeTo(0.4, 1e-9));
  });

  test('a flat picture has no edges', () {
    expect(run(Work.edges), 0);
  });

  test('blur keeps a flat picture as it is', () {
    expect(run(Work.blur), closeTo(0.4, 1e-9));
  });

  test('RGBA turns gray YUV into gray', () {
    // 298 * (128 - 16) / 256 = 130.375: video range made full.
    expect(run(Work.rgba, y: 128), closeTo(130 / 255, 1e-9));
  });

  test('edges finds a step', () {
    const w = 16;
    const h = 8;
    final bytes = Uint8List(w * h);
    for (var y = 0; y < h; y++) {
      for (var x = w ~/ 2; x < w; x++) {
        bytes[y * w + x] = 255;
      }
    }
    final share = worker.run(
      Work.edges,
      y: worker.copy(0, bytes),
      width: w,
      height: h,
      yStride: w,
    );
    // The two columns at the step, of the 14 × 6 inside.
    expect(share, closeTo(2 / 14, 1e-9));
  });

  test('the CPU time of the app grows', () {
    final before = cpuSeconds();
    var x = 0;
    for (var i = 0; i < 20000000; i++) {
      x ^= i;
    }
    expect(x, isNot(-1));
    expect(cpuSeconds(), greaterThan(before));
  });

  test('the works in Dart, for the web, give what works.c gives', () {
    // A picture with edges and color: 37 × 23 in rows of 40, NV12.
    const w = 37, h = 23, stride = 40;
    final y = Uint8List(stride * h);
    final uv = Uint8List(stride * ((h + 1) ~/ 2));
    for (var i = 0; i < y.length; i++) {
      y[i] = (i * 37 + (i ~/ stride) * 11) % 256;
    }
    for (var i = 0; i < uv.length; i++) {
      uv[i] = (i * 53 + 7) % 256;
    }
    final dart = DartWorks();
    for (final work in [Work.brightness, Work.edges, Work.blur, Work.rgba]) {
      final yPlane = worker.copy(0, y);
      final uPlane = worker.copy(1, uv);
      final c = worker.run(
        work,
        y: yPlane,
        u: uPlane,
        v: Pointer<Uint8>.fromAddress(uPlane.address + 1),
        width: w,
        height: h,
        yStride: stride,
        uvStride: stride,
        uvStep: 2,
      );
      final inDart = dart.run(
        work,
        YuvPicture(
          y: y,
          u: uv,
          v: Uint8List.sublistView(uv, 1),
          width: w,
          height: h,
          yStride: stride,
          uvStride: stride,
          uvStep: 2,
        ),
      );
      expect(inDart, closeTo(c, 1e-12), reason: work.name);
      expect(DartWorks.last(work), inDart);
    }
  });

  test('RGBA in Dart takes gray as YUV gives it', () {
    // 4 × 2 RGBA of one gray, in rows of 5 pixels.
    final rgba = Uint8List(5 * 4 * 2)..fillRange(0, 40, 100);
    final gray = DartWorks().grayOf(rgba, 4, 2, 20);
    // (66 + 129 + 25) * 100 / 256 + 16, as BT.601 video range.
    expect(gray.y.sublist(0, 8), everyElement(((220 * 100 + 128) >> 8) + 16));
    expect(
      DartWorks().runPacked(Work.rgba, rgba, 4, 2, 20),
      closeTo(100 / 255, 1e-9),
    );
  });

  test('a native allocation stays usable', () {
    final p = malloc<Uint8>(4);
    malloc.free(p);
  });
}
