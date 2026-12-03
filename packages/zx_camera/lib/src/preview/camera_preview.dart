import 'package:flutter/widgets.dart';

import '../camera/camera.dart';
import '../platform/camera_platform.dart';
import 'preview_layout.dart';

/// The preview of a camera.
///
/// Fills the space it is given, upright in every orientation of the screen.
class ZxCameraPreview extends StatelessWidget {
  /// Creates a preview of [camera].
  const ZxCameraPreview(
    this.camera, {
    super.key,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.overlayBuilder,
    this.placeholder = const SizedBox.expand(),
  });

  /// The camera. The preview neither opens nor closes it.
  final ZxCamera camera;

  /// How the picture fills the space: not [BoxFit.none] or [BoxFit.scaleDown].
  final BoxFit fit;

  /// Where the picture is if it does not have the shape of the space.
  final Alignment alignment;

  /// Builds what is drawn over the picture, for example what a processor
  /// found: the layout turns its place in a frame into one on the screen.
  ///
  /// Built while the layout is known, also while the camera is paused or
  /// interrupted and shows the placeholder, and again when the layout changes:
  /// not with every frame.
  final Widget Function(BuildContext context, ZxPreviewLayout layout)?
  overlayBuilder;

  /// Shown while there is no picture, under the overlay.
  final Widget placeholder;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: camera.view,
    builder: (context, view, _) => view == null
        ? placeholder
        : LayoutBuilder(
            builder: (context, constraints) =>
                _build(context, view, constraints.biggest),
          ),
  );

  Widget _build(BuildContext context, CameraView view, Size size) {
    final layout = ZxPreviewLayout(
      pictureSize: view.geometry.uprightSize,
      viewSize: size,
      fit: fit,
      alignment: alignment,
    );
    final texture = view.texture;
    final overlay = overlayBuilder?.call(context, layout);
    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        if (texture == null)
          placeholder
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
}

/// A texture turned and mirrored to the picture.
class _Picture extends StatelessWidget {
  const _Picture(this.texture);

  final PreviewTexture texture;

  @override
  Widget build(BuildContext context) => Transform.flip(
    flipX: texture.mirrored,
    child: RotatedBox(
      quarterTurns: texture.rotation ~/ 90,
      child: Texture(textureId: texture.id),
    ),
  );
}
