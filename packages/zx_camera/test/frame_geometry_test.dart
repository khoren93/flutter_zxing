import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:zx_camera/src/frames/frame_geometry.dart';

Matcher _near(Offset p) => within<Offset>(distance: 1e-9, from: p);

Matcher _nearRect(Rect r) => within<Rect>(distance: 1e-9, from: r);

void main() {
  // The top left corner of a frame as delivered, in the picture.
  const corners = <(int, bool), Offset>{
    (0, false): Offset(0, 0),
    (90, false): Offset(1, 0),
    (180, false): Offset(1, 1),
    (270, false): Offset(0, 1),
    (0, true): Offset(1, 0),
    (90, true): Offset(0, 0),
    (180, true): Offset(0, 1),
    (270, true): Offset(1, 1),
  };

  group('evenPixels', () {
    const g = ZxFrameGeometry(width: 15, height: 11);

    test('grows to even coordinates', () {
      expect(
        evenPixels(g, const Rect.fromLTWH(3, 5, 4, 2)),
        const Rect.fromLTRB(2, 4, 8, 8),
      );
      expect(
        evenPixels(g, const Rect.fromLTRB(2.5, 4, 7.2, 7.9)),
        const Rect.fromLTRB(2, 4, 8, 8),
      );
    });

    test('cuts to the size', () {
      expect(
        evenPixels(g, const Rect.fromLTRB(-10, -10, 99, 99)),
        const Rect.fromLTRB(0, 0, 15, 11),
      );
      expect(evenPixels(g, const Rect.fromLTRB(16, 0, 18, 2)), isNull);
      expect(evenPixels(g, const Rect.fromLTRB(4, 4, 4, 8)), isNull);
      expect(
        () => g.cropped(const Rect.fromLTRB(16, 0, 18, 2)),
        throwsArgumentError,
      );
    });

    test('the geometry is that of the grown pixels', () {
      final c = g.cropped(const Rect.fromLTWH(3, 5, 4, 2));
      expect((c.width, c.height), (6, 4));
      expect(c.toPicture(Offset.zero), _near(g.toPicture(const Offset(2, 4))));
    });
  });

  for (final MapEntry(key: (rotation, mirrored), value: corner)
      in corners.entries) {
    group('rotation $rotation, mirrored: $mirrored', () {
      final whole = ZxFrameGeometry(
        width: 1920,
        height: 1080,
        rotation: rotation,
        mirrored: mirrored,
      );
      final cropped = whole.cropped(const Rect.fromLTWH(200, 100, 640, 480));

      test('the top left pixel', () {
        expect(whole.toPicture(Offset.zero), _near(corner));
      });

      test('there and back', () {
        for (final g in [
          whole,
          cropped,
          cropped.scaled(320, 200),
          cropped.upright(),
          cropped.upright().scaled(224, 224),
        ]) {
          const p = Offset(30, 70);
          expect(g.fromPicture(g.toPicture(p)), _near(p));
          const r = Rect.fromLTWH(10, 20, 30, 40);
          expect(g.rectFromPicture(g.rectToPicture(r)), _nearRect(r));
        }
      });

      test('a cropped pixel keeps its place', () {
        expect(
          cropped.toPicture(const Offset(30, 70)),
          _near(whole.toPicture(const Offset(230, 170))),
        );
      });

      test('a scaled pixel keeps its place', () {
        expect(
          cropped.scaled(320, 120).toPicture(const Offset(15, 17.5)),
          _near(cropped.toPicture(const Offset(30, 70))),
        );
      });

      test('an upright pixel keeps its place', () {
        final upright = cropped.upright();
        expect(upright.rotation, 0);
        expect(upright.size, cropped.uprightSize);
        const p = Offset(30, 70);
        final turned = switch (rotation) {
          90 => Offset(480 - p.dy, p.dx),
          180 => Offset(640 - p.dx, 480 - p.dy),
          270 => Offset(p.dy, 640 - p.dx),
          _ => p,
        };
        expect(upright.toPicture(turned), _near(cropped.toPicture(p)));
      });
    });
  }
}
