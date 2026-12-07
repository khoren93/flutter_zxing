import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../camera/camera.dart';
import '../platform/camera_platform.dart';
import '../platform/web_camera_platform_none.dart'
    if (dart.library.js_interop) '../platform/web_camera_platform.dart';
import 'preview_layout.dart';

/// The preview of a camera.
///
/// Fills the space it is given, upright in every orientation of the screen.
/// Where the space has no end, as in a column or a list, it takes the shape of
/// the picture: as wide as it may be and as high as the picture is then, or
/// the other way round.
class ZxCameraPreview extends StatefulWidget {
  /// Creates a preview of [camera].
  const ZxCameraPreview(
    this.camera, {
    super.key,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.overlayBuilder,
    this.onLayout,
    this.placeholder = const SizedBox.expand(),
  });

  /// The camera. The preview neither opens nor closes it.
  final ZxCamera camera;

  /// How the picture fills the space: not [BoxFit.none] or [BoxFit.scaleDown].
  final BoxFit fit;

  /// Where the picture is if it does not have the shape of the space.
  final AlignmentGeometry alignment;

  /// Builds what is drawn over the picture, for example what a processor
  /// found: the layout turns its place in a frame into one on the screen.
  ///
  /// Built while the layout is known, also while the camera is paused or
  /// interrupted and shows the placeholder, and again when the layout changes:
  /// not with every frame. There is no layout, and no overlay, while the
  /// camera is closed and while it opens anew after `configure`: what the
  /// overlay keeps in its state does not last over that.
  final Widget Function(BuildContext context, ZxPreviewLayout layout)?
  overlayBuilder;

  /// Called when the layout is known and whenever it changes, after the frame
  /// that shows it: for what follows the layout outside of the widgets, like
  /// the `crop` of `ZxCamera.images` or a window that a processor is told.
  final ValueChanged<ZxPreviewLayout>? onLayout;

  /// Shown while there is no picture, under the overlay.
  final Widget placeholder;

  @override
  State<ZxCameraPreview> createState() => _ZxCameraPreviewState();
}

class _ZxCameraPreviewState extends State<ZxCameraPreview> {
  /// The shape of the last picture, for a space without an end.
  Size? _shape;

  /// The layout now, what [ZxCameraPreview.onLayout] was told last, and whether
  /// it is going to be told after the frame.
  ZxPreviewLayout? _latest;
  ZxPreviewLayout? _told;
  bool _isTelling = false;

  @override
  void didUpdateWidget(ZxCameraPreview old) {
    super.didUpdateWidget(old);
    if (old.camera != widget.camera) {
      _shape = null;
      _told = null;
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: cameraView(widget.camera),
    builder: (context, view, _) => LayoutBuilder(
      builder: (context, constraints) {
        final size = _sizeIn(context, constraints, view);
        return SizedBox.fromSize(
          size: size,
          child: view == null
              ? widget.placeholder
              : _build(context, view, size),
        );
      },
    ),
  );

  /// All of the space, or what the shape of the picture makes of the side that
  /// has no end.
  Size _sizeIn(
    BuildContext context,
    BoxConstraints constraints,
    CameraView? view,
  ) {
    if (view != null) {
      _shape = view.geometry.uprightSize;
    }
    if (constraints.hasBoundedWidth && constraints.hasBoundedHeight) {
      return constraints.biggest;
    }
    final shape = _shape ?? _expectedShape(context);
    if (constraints.hasBoundedWidth) {
      final width = constraints.maxWidth;
      return constraints.constrain(Size(width, width / shape.aspectRatio));
    }
    if (constraints.hasBoundedHeight) {
      final height = constraints.maxHeight;
      return constraints.constrain(Size(height * shape.aspectRatio, height));
    }
    return constraints.constrain(shape);
  }

  /// The shape the picture is likely to have, before a camera is open: that of
  /// the resolution asked for, upright on a device that is held upright.
  Size _expectedShape(BuildContext context) {
    final resolution = widget.camera.config.resolution;
    final size = Size(
      resolution.width.toDouble(),
      resolution.height.toDouble(),
    );
    final isHandheld =
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    final isUpright =
        MediaQuery.maybeOrientationOf(context) == Orientation.portrait;
    return isHandheld && isUpright ? size.flipped : size;
  }

  Widget _build(BuildContext context, CameraView view, Size size) {
    final layout = ZxPreviewLayout(
      pictureSize: view.geometry.uprightSize,
      viewSize: size,
      fit: widget.fit,
      alignment: widget.alignment.resolve(Directionality.maybeOf(context)),
    );
    _tell(layout);
    final texture = view.texture;
    final overlay = widget.overlayBuilder?.call(context, layout);
    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        if (texture == null)
          widget.placeholder
        else
          ClipRect(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fromRect(
                  rect: layout.pictureRect,
                  child: _Picture(texture),
                ),
              ],
            ),
          ),
        ?overlay,
      ],
    );
  }

  /// Tells the layout after the frame, if it is another one then.
  void _tell(ZxPreviewLayout layout) {
    _latest = layout;
    if (_isTelling || widget.onLayout == null || layout == _told) {
      return;
    }
    _isTelling = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _isTelling = false;
      final layout = _latest;
      if (mounted && layout != null && layout != _told) {
        _told = layout;
        widget.onLayout?.call(layout);
      }
    });
  }
}

/// A texture turned and mirrored to the picture.
class _Picture extends StatelessWidget {
  const _Picture(this.texture);

  final PreviewTexture texture;

  @override
  Widget build(BuildContext context) => kIsWeb
      // The element of a camera of the browser shows the picture as it is.
      ? HtmlElementView(viewType: previewViewType, creationParams: texture.id)
      : Transform.flip(
          flipX: texture.mirrored,
          child: RotatedBox(
            quarterTurns: texture.rotation ~/ 90,
            child: Texture(textureId: texture.id),
          ),
        );
}
