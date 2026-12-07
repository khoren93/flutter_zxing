// The real tasks on pictures made here: what they find, and where it is.
import 'dart:ffi';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:dartcv4/dartcv.dart' as cv;
import 'package:ffi/ffi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zx_camera/zx_camera.dart';
import 'package:zx_camera_example/src/vision/hue.dart';
import 'package:zx_camera_example/src/vision/models.dart';
import 'package:zx_camera_example/src/vision/picture.dart';
import 'package:zx_camera_example/src/vision/seen.dart';
import 'package:zx_camera_example/src/vision/vision.dart';
import 'package:zx_camera_example/src/works.dart';

/// A YUV 4:2:0 frame in native memory, as a camera gives it.
class Frame {
  Frame(this.width, this.height, {this.rotation = 0, this.mirrored = false})
    : y = calloc<Uint8>(width * height),
      uv = calloc<Uint8>(width * height ~/ 2) {
    uvBytes.fillRange(0, uvBytes.length, 128);
  }

  final int width;
  final int height;
  final int rotation;
  final bool mirrored;
  final Pointer<Uint8> y;
  final Pointer<Uint8> uv;

  Uint8List get yBytes => y.asTypedList(width * height);
  Uint8List get uvBytes => uv.asTypedList(width * height ~/ 2);

  /// Sets the pixels of [rect] to [luma], and U and V where given.
  void fill(Rect rect, int luma, {int? u, int? v}) {
    for (var row = rect.top.toInt(); row < rect.bottom; row++) {
      for (var x = rect.left.toInt(); x < rect.right; x++) {
        yBytes[row * width + x] = luma;
        if (u != null && v != null) {
          final i = (row ~/ 2) * width + (x ~/ 2) * 2;
          uvBytes[i] = u;
          uvBytes[i + 1] = v;
        }
      }
    }
  }

  /// NV12: U then V, one byte apart.
  Picture get picture => Picture(
    y: y,
    u: uv,
    v: Pointer.fromAddress(uv.address + 1),
    width: width,
    height: height,
    yStride: width,
    uvStride: width,
    uvStep: 2,
    geometry: ZxFrameGeometry(
      width: width,
      height: height,
      rotation: rotation,
      mirrored: mirrored,
    ),
  );

  void free() {
    calloc
      ..free(y)
      ..free(uv);
  }
}

final _models = Directory('assets/models');
bool get _haveModels =>
    File('${_models.path}/${Model.faces.file}').existsSync() &&
    File('${_models.path}/${Model.objects.file}').existsSync() &&
    File('${_models.path}/${Model.qrDetectorWeights.file}').existsSync();

Matcher _near(Offset expected, [double distance = 0.03]) => predicate<Offset>(
  (p) => (p - expected).distance < distance,
  'within $distance of $expected',
);

void main() {
  final frames = <Frame>[];
  Frame frame(int w, int h, {int rotation = 0, bool mirrored = false}) =>
      Frame(w, h, rotation: rotation, mirrored: mirrored)..let(frames.add);
  tearDown(() {
    for (final f in frames) {
      f.free();
    }
    frames.clear();
  });

  test('upright pictures are turned as the geometry says', () {
    for (final rotation in [0, 90, 180, 270]) {
      final f = frame(6, 4, rotation: rotation);
      for (var i = 0; i < 24; i++) {
        f.yBytes[i] = i * 10;
      }
      final upright = Upright();
      final size = f.picture.uprightSize;
      final mat = upright.of(f.picture, size.width.toInt());
      expect((mat.cols, mat.rows), (size.width.toInt(), size.height.toInt()));
      final data = mat.data;
      for (var py = 0; py < mat.rows; py++) {
        for (var px = 0; px < mat.cols; px++) {
          final pixel = f.picture.geometry.fromPicture(
            Offset((px + 0.5) / mat.cols, (py + 0.5) / mat.rows),
          );
          final x = pixel.dx.floor(), y = pixel.dy.floor();
          expect(
            data[py * mat.cols + px],
            f.yBytes[y * 6 + x],
            reason: 'rotation $rotation at ($px, $py)',
          );
        }
      }
      mat.dispose();
      upright.dispose();
    }
  });

  test('upright pictures have the colors of the frame', () {
    final f = frame(8, 8)
      ..fill(const Rect.fromLTWH(0, 0, 8, 8), 94, u: 103, v: 202);
    final upright = Upright();
    final mat = upright.of(f.picture, 8, color: true);
    final bgr = mat.data.sublist(0, 3);
    // Red, as BT.601 video range makes it.
    expect(bgr[2], greaterThan(190));
    expect(bgr[1], lessThan(60));
    expect(bgr[0], lessThan(60));
    mat.dispose();
    upright.dispose();
  });

  test('document finds the page and straightens it', () {
    final f = frame(640, 360)..fill(const Rect.fromLTWH(0, 0, 640, 360), 40);
    // A white page, a little turned.
    final page = [
      const Offset(200, 60),
      const Offset(460, 80),
      const Offset(440, 320),
      const Offset(180, 300),
    ];
    final path = Path()..addPolygon(page, true);
    for (var y = 0; y < 360; y++) {
      for (var x = 0; x < 640; x++) {
        if (path.contains(Offset(x + 0.5, y + 0.5))) {
          f.yBytes[y * 640 + x] = 230;
        }
      }
    }
    final vision = Document();
    final seen = vision.run(f.picture);
    vision.dispose();
    expect(seen.summary, 'a page, 4 corners, straightened');
    final outline = seen.marks.single as Outline;
    for (final (i, corner) in page.indexed) {
      expect(
        outline.points[i],
        _near(Offset(corner.dx / 640, corner.dy / 360)),
        reason: 'corner $i, from the top left, clockwise',
      );
    }
    final straight = seen.page!;
    expect(straight.pixels.length, straight.width * straight.height);
    // The middle of the straightened page is the page.
    expect(
      straight.pixels[(straight.height ~/ 2) * straight.width +
          straight.width ~/ 2],
      greaterThan(200),
    );
  });

  test('sharpness tells a sharp picture from a flat one', () {
    final vision = Sharpness();
    final flat = frame(320, 240)
      ..fill(const Rect.fromLTWH(0, 0, 320, 240), 128);
    final blurred = vision.run(flat.picture);
    expect(blurred.level, 0);
    expect(blurred.summary, startsWith('blurred'));
    final sharp = frame(320, 240);
    for (var y = 0; y < 240; y++) {
      for (var x = 0; x < 320; x++) {
        sharp.yBytes[y * 320 + x] = (x ~/ 4 + y ~/ 4).isEven ? 20 : 235;
      }
    }
    final seen = vision.run(sharp.picture);
    expect(seen.level, greaterThan(Sharpness.sharp));
    expect(seen.summary, startsWith('in focus'));
  });

  test('color finds the patch of the color asked for, and only it', () {
    final f = frame(320, 240)
      ..fill(const Rect.fromLTWH(0, 0, 320, 240), 128)
      // Red at the low right of the picture.
      ..fill(const Rect.fromLTWH(220, 150, 60, 60), 94, u: 103, v: 202);
    final vision = ColorPatch();
    final seen = vision.run(f.picture);
    expect(seen.summary, startsWith('red, '));
    expect(seen.summary, endsWith('low right'));
    final ring = seen.marks.single as Ring;
    expect(ring.center, _near(const Offset(250 / 320, 180 / 240)));
    vision.receive(Hue.blue.name);
    expect(vision.run(f.picture).summary, 'no blue');
    vision.dispose();
  });

  test('motion sees what moves, and not what stands', () {
    final random = math.Random(1);
    final f = frame(320, 240);
    final vision = Motion();
    void noise() {
      for (var i = 0; i < f.yBytes.length; i++) {
        f.yBytes[i] = 100 + random.nextInt(8);
      }
    }

    for (var i = 0; i < 30; i++) {
      noise();
      vision.run(f.picture);
    }
    noise();
    expect(vision.run(f.picture).summary, 'nothing moves');
    noise();
    f.fill(const Rect.fromLTWH(40, 60, 80, 80), 240);
    final seen = vision.run(f.picture);
    expect(seen.summary, endsWith('% of the picture moves'));
    final box = seen.marks.whereType<Outline>().single;
    expect(box.label, 'moving');
    expect(box.points.first, _near(const Offset(40 / 320, 60 / 240), 0.05));
    vision.dispose();
  });

  test('tracking follows points, and says where they go', () {
    final random = math.Random(2);
    final texture = Uint8List(400 * 300);
    // Squares of random shades: corners to follow.
    for (var by = 0; by < 300; by += 10) {
      for (var bx = 0; bx < 400; bx += 10) {
        final shade = random.nextInt(200) + 20;
        for (var y = by; y < by + 10; y++) {
          for (var x = bx; x < bx + 10; x++) {
            texture[y * 400 + x] = shade;
          }
        }
      }
    }
    final f = frame(360, 240);
    void at(int dx) {
      for (var y = 0; y < 240; y++) {
        for (var x = 0; x < 360; x++) {
          f.yBytes[y * 360 + x] = texture[(y + 20) * 400 + x + 20 - dx];
        }
      }
    }

    final vision = Tracking();
    at(0);
    expect(vision.run(f.picture).summary, startsWith('found '));
    at(4);
    final seen = vision.run(f.picture);
    expect(seen.summary, contains('moving right 4 px a frame'));
    expect(seen.direction!.dx, greaterThan(0));
    vision.dispose();
  });

  test('tracking says left for the same motion in a mirrored picture', () {
    final f = frame(360, 240, mirrored: true);
    final random = math.Random(3);
    final texture = Uint8List(400 * 240);
    for (var by = 0; by < 240; by += 10) {
      for (var bx = 0; bx < 400; bx += 10) {
        final shade = random.nextInt(200) + 20;
        for (var y = by; y < by + 10; y++) {
          for (var x = bx; x < bx + 10; x++) {
            texture[y * 400 + x] = shade;
          }
        }
      }
    }
    void at(int dx) {
      for (var y = 0; y < 240; y++) {
        for (var x = 0; x < 360; x++) {
          f.yBytes[y * 360 + x] = texture[y * 400 + x + 20 - dx];
        }
      }
    }

    final vision = Tracking();
    at(0);
    vision.run(f.picture);
    at(4);
    expect(vision.run(f.picture).summary, contains('moving left'));
    vision.dispose();
  });

  test('markers are found, with their ids, where they are', () {
    final f = frame(640, 480)..fill(const Rect.fromLTWH(0, 0, 640, 480), 255);
    final dictionary = cv.ArucoDictionary.predefined(
      cv.PredefinedDictionaryType.DICT_4X4_50,
    );
    for (final (id, left, top) in [(7, 80, 100), (23, 360, 200)]) {
      final marker = dictionary.generateImageMarker(id, 160);
      final pixels = marker.data;
      for (var y = 0; y < 160; y++) {
        for (var x = 0; x < 160; x++) {
          f.yBytes[(top + y) * 640 + left + x] = pixels[y * 160 + x];
        }
      }
      marker.dispose();
    }
    final vision = Markers();
    final seen = vision.run(f.picture);
    vision.dispose();
    expect(seen.summary, '2 markers: 7, 23');
    final seven = seen.marks.whereType<Outline>().firstWhere(
      (m) => m.label == 'id 7',
    );
    expect(seven.points.first, _near(const Offset(80 / 640, 100 / 480), 0.02));
  });

  test('the networks run on a picture with nothing in it', () {
    final models = Models.at(_models.path);
    final f = frame(640, 480)..fill(const Rect.fromLTWH(0, 0, 640, 480), 128);
    for (final (work, nothing) in [
      (Work.faces, 'no face'),
      (Work.codes, 'no code'),
      (Work.objects, 'nothing known'),
    ]) {
      final vision = Vision.create(work, models);
      expect(vision.run(f.picture).summary, nothing, reason: work.name);
      vision.dispose();
    }
  }, skip: _haveModels ? false : 'make camera-models first');
}

extension<T> on T {
  void let(void Function(T) f) => f(this);
}
