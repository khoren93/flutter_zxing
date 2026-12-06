import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zx_camera/zx_camera.dart';

Matcher _near(Offset p) => within<Offset>(distance: 1e-9, from: p);

Matcher _nearRect(Rect r) => within<Rect>(distance: 1e-9, from: r);

void main() {
  const frame = ZxFrameGeometry(width: 1920, height: 1080, rotation: 90);
  const view = Size(400, 400);

  ZxPreviewLayout layout(
    BoxFit fit, [
    Alignment alignment = Alignment.center,
  ]) => ZxPreviewLayout(
    pictureSize: frame.uprightSize,
    viewSize: view,
    fit: fit,
    alignment: alignment,
  );

  test('cover cuts the picture', () {
    final l = layout(BoxFit.cover);
    expect(l.pictureRect.width, closeTo(400, 1e-9));
    expect(l.pictureRect.height, closeTo(400 * 16 / 9, 1e-9));
    expect(l.pictureRect.center, _near(const Offset(200, 200)));
    expect(l.visible, _nearRect(const Rect.fromLTRB(0, 7 / 32, 1, 25 / 32)));
  });

  test('cover with an alignment', () {
    expect(
      layout(BoxFit.cover, Alignment.topCenter).visible,
      _nearRect(const Rect.fromLTRB(0, 0, 1, 9 / 16)),
    );
  });

  test('contain shows all of it', () {
    final l = layout(BoxFit.contain);
    expect(l.pictureRect, _nearRect(const Rect.fromLTWH(87.5, 0, 225, 400)));
    expect(l.visible, _nearRect(const Rect.fromLTRB(0, 0, 1, 1)));
  });

  test('fill stretches', () {
    expect(layout(BoxFit.fill).pictureRect, _nearRect(Offset.zero & view));
  });

  test('frame and view, there and back', () {
    for (final fit in [BoxFit.cover, BoxFit.contain, BoxFit.fill]) {
      final l = layout(fit);
      const p = Offset(300, 200);
      expect(l.viewToFrame(frame, l.frameToView(frame, p)), _near(p));
      expect(
        l.toPicture(l.toView(const Offset(0.2, 0.7))),
        _near(const Offset(0.2, 0.7)),
      );
    }
  });

  test('nothing to see', () {
    for (final (picture, view) in [
      (Size.zero, view),
      (frame.uprightSize, Size.zero),
    ]) {
      final l = ZxPreviewLayout(pictureSize: picture, viewSize: view);
      expect(l.visible, Rect.zero);
      expect(l.toPicture(const Offset(3, 4)), Offset.zero);
      expect(l.toView(const Offset(0.5, 0.5)), Offset.zero);
      expect(l.viewRectToPicture(Offset.zero & view), isNull);
    }
  });

  test('a window in the picture', () {
    final l = layout(BoxFit.contain);
    expect(
      l.viewRectToPicture(const Rect.fromLTWH(200, 100, 400, 200)),
      _nearRect(const Rect.fromLTRB(0.5, 0.25, 1, 0.75)),
    );
    expect(l.viewRectToPicture(const Rect.fromLTWH(0, 0, 80, 80)), isNull);
  });

  test('a part of the picture in the view', () {
    const part = Rect.fromLTRB(0.5, 0.25, 1, 0.75);
    for (final fit in [BoxFit.contain, BoxFit.cover]) {
      final l = layout(fit);
      final inView = l.pictureRectToView(part);
      expect(inView.topLeft, _near(l.toView(part.topLeft)));
      expect(inView.bottomRight, _near(l.toView(part.bottomRight)));
    }
    expect(
      layout(
        BoxFit.contain,
      ).viewRectToPicture(layout(BoxFit.contain).pictureRectToView(part)),
      _nearRect(part),
    );
  });

  test('a rectangle of the view is cut to the frame', () {
    final l = layout(BoxFit.contain);
    expect(
      l.viewRectToFrame(frame, Offset.zero & view),
      _nearRect(const Rect.fromLTWH(0, 0, 1920, 1080)),
    );
    expect(l.viewRectToFrame(frame, const Rect.fromLTWH(0, 0, 50, 50)), isNull);
  });
}
