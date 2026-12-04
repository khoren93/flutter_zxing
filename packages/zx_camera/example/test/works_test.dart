import 'dart:ffi';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:flutter_test/flutter_test.dart';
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

  test('a native allocation stays usable', () {
    final p = malloc<Uint8>(4);
    malloc.free(p);
  });
}
