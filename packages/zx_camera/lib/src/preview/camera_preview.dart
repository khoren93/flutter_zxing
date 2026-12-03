import 'package:flutter/widgets.dart';

import '../camera/camera.dart';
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
  Widget build(BuildContext context) => throw UnimplementedError();
}
