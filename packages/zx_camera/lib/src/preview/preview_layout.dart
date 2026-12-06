import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../frames/frame_geometry.dart';

/// Where the preview draws the picture in its widget: turns places in the
/// picture, and pixels of frames, into places in the view and back.
///
/// `ZxCameraPreview` hands it to its overlay and to its `onLayout`; see
/// [ZxFrameGeometry] for the coordinate spaces.
///
/// Places and the rectangles of the picture and of frames are turned as they
/// are, also those outside of the view. What starts from a rectangle of the
/// view is cut to the picture or the frame, and is `null` if nothing is left.
@immutable
final class ZxPreviewLayout {
  /// The layout of a picture of [pictureSize], of which only the shape matters,
  /// fitted into a widget of [viewSize]. [fit] is one that does not depend on
  /// the size of the picture: not [BoxFit.none] or [BoxFit.scaleDown].
  factory ZxPreviewLayout({
    required Size pictureSize,
    required Size viewSize,
    BoxFit fit = BoxFit.cover,
    Alignment alignment = Alignment.center,
  }) {
    assert(
      fit != BoxFit.none && fit != BoxFit.scaleDown,
      'the fit depends on the size of the picture',
    );
    if (pictureSize.isEmpty || viewSize.isEmpty) {
      return ZxPreviewLayout._(viewSize, Rect.zero);
    }
    final fitted = applyBoxFit(fit, pictureSize, viewSize);
    final source = alignment.inscribe(fitted.source, Offset.zero & pictureSize);
    final target = alignment.inscribe(
      fitted.destination,
      Offset.zero & viewSize,
    );
    final scaleX = target.width / source.width;
    final scaleY = target.height / source.height;
    return ZxPreviewLayout._(
      viewSize,
      Rect.fromLTWH(
        target.left - source.left * scaleX,
        target.top - source.top * scaleY,
        pictureSize.width * scaleX,
        pictureSize.height * scaleY,
      ),
    );
  }

  const ZxPreviewLayout._(this.viewSize, this.pictureRect);

  /// Size of the preview widget.
  final Size viewSize;

  /// Where the whole picture is in the view: larger than the view where the
  /// fit cuts it off.
  final Rect pictureRect;

  /// The part of the picture that is visible, in fractions of it; empty if
  /// there is nothing to see.
  Rect get visible {
    if (pictureRect.isEmpty) {
      return Rect.zero;
    }
    final shown = pictureRect.intersect(Offset.zero & viewSize);
    return Rect.fromPoints(
      toPicture(shown.topLeft),
      toPicture(shown.bottomRight),
    );
  }

  /// The place in the view of a place in the picture.
  Offset toView(Offset picture) => Offset(
    pictureRect.left + picture.dx * pictureRect.width,
    pictureRect.top + picture.dy * pictureRect.height,
  );

  /// The place in the picture of a place in the view.
  Offset toPicture(Offset view) => pictureRect.isEmpty
      ? Offset.zero
      : Offset(
          (view.dx - pictureRect.left) / pictureRect.width,
          (view.dy - pictureRect.top) / pictureRect.height,
        );

  /// The place in the view of a part of the picture: of a window given in
  /// fractions of it, for example.
  Rect pictureRectToView(Rect picture) =>
      Rect.fromPoints(toView(picture.topLeft), toView(picture.bottomRight));

  /// The part of the picture behind a rectangle of the view, cut to the
  /// picture; `null` if there is none. A window on the screen, for a processor
  /// to look at: it stays right when the frames turn.
  Rect? viewRectToPicture(Rect view) {
    final part = Rect.fromPoints(
      toPicture(view.topLeft),
      toPicture(view.bottomRight),
    ).intersect(const Rect.fromLTWH(0, 0, 1, 1));
    return part.isEmpty ? null : part;
  }

  /// The place in the view of a pixel of a frame.
  Offset frameToView(ZxFrameGeometry frame, Offset pixel) =>
      toView(frame.toPicture(pixel));

  /// The pixel of a frame at a place in the view.
  Offset viewToFrame(ZxFrameGeometry frame, Offset view) =>
      frame.fromPicture(toPicture(view));

  /// The place in the view of a rectangle of pixels of a frame.
  Rect frameRectToView(ZxFrameGeometry frame, Rect pixels) => Rect.fromPoints(
    frameToView(frame, pixels.topLeft),
    frameToView(frame, pixels.bottomRight),
  );

  /// The pixels of a frame behind a rectangle of the view, cut to the frame;
  /// `null` if there are none.
  Rect? viewRectToFrame(ZxFrameGeometry frame, Rect view) {
    final pixels = Rect.fromPoints(
      viewToFrame(frame, view.topLeft),
      viewToFrame(frame, view.bottomRight),
    ).intersect(Offset.zero & frame.size);
    return pixels.isEmpty ? null : pixels;
  }

  @override
  bool operator ==(Object other) =>
      other is ZxPreviewLayout &&
      other.viewSize == viewSize &&
      other.pictureRect == pictureRect;

  @override
  int get hashCode => Object.hash(viewSize, pictureRect);

  @override
  String toString() => 'ZxPreviewLayout($pictureRect in $viewSize)';
}
