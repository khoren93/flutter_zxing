import 'package:meta/meta.dart';

import 'camera_device.dart';

/// What to open a camera with.
@immutable
final class ZxCameraConfig {
  /// Creates a configuration.
  const ZxCameraConfig({
    this.selector = ZxCameraSelector.back,
    this.resolution = ZxCameraResolution.fullHd,
    this.frameRate = const ZxFrameRate(30),
    this.mirror = ZxMirror.front,
    this.preview = true,
    this.matchPreviewColors = true,
  });

  /// Which camera.
  final ZxCameraSelector selector;

  /// The size of the frames.
  final ZxCameraResolution resolution;

  /// Frames per second.
  final ZxFrameRate frameRate;

  /// When the preview is a mirror image.
  final ZxMirror mirror;

  /// Whether there is a preview. Without one the camera spends no power on it:
  /// for apps that only process frames.
  final bool preview;

  /// Whether the preview shows the colors of the frames exactly. Flutter draws
  /// every YUV frame with the BT.601 matrix, while iPhones give frames of HD
  /// and more in BT.709: the preview would show saturated colors dull, such as
  /// red at 229 of 255 instead of 250. Then each frame is copied for the
  /// preview in BT.601, on the GPU, at about 2 mW and 2 % of a core more on an
  /// iPhone 17 Pro Max; the frames for processors are left as they are.
  /// `false` saves that where the colors of the preview do not matter.
  ///
  /// Only iOS 16 and newer copy: on macOS the camera gives such frames itself,
  /// and the other platforms show their colors as they are.
  final bool matchPreviewColors;

  /// A copy with the given values.
  ZxCameraConfig copyWith({
    ZxCameraSelector? selector,
    ZxCameraResolution? resolution,
    ZxFrameRate? frameRate,
    ZxMirror? mirror,
    bool? preview,
    bool? matchPreviewColors,
  }) => ZxCameraConfig(
    selector: selector ?? this.selector,
    resolution: resolution ?? this.resolution,
    frameRate: frameRate ?? this.frameRate,
    mirror: mirror ?? this.mirror,
    preview: preview ?? this.preview,
    matchPreviewColors: matchPreviewColors ?? this.matchPreviewColors,
  );

  @override
  bool operator ==(Object other) =>
      other is ZxCameraConfig &&
      other.selector == selector &&
      other.resolution == resolution &&
      other.frameRate == frameRate &&
      other.mirror == mirror &&
      other.preview == preview &&
      other.matchPreviewColors == matchPreviewColors;

  @override
  int get hashCode => Object.hash(
    selector,
    resolution,
    frameRate,
    mirror,
    preview,
    matchPreviewColors,
  );

  @override
  String toString() =>
      'ZxCameraConfig($selector, $resolution, $frameRate, ${mirror.name}, '
      'preview: $preview, matchPreviewColors: $matchPreviewColors)';
}

/// Which camera to open.
@immutable
final class ZxCameraSelector {
  /// The main camera looking [facing]; the device's default camera if none
  /// looks there, as on a computer.
  const ZxCameraSelector.facing(ZxCameraFacing this.facing) : id = null;

  /// The camera with this [ZxCameraDevice.id].
  const ZxCameraSelector.device(String this.id) : facing = null;

  /// The main back camera.
  static const ZxCameraSelector back = ZxCameraSelector.facing(
    ZxCameraFacing.back,
  );

  /// The main front camera.
  static const ZxCameraSelector front = ZxCameraSelector.facing(
    ZxCameraFacing.front,
  );

  /// Where it looks, if chosen by that.
  final ZxCameraFacing? facing;

  /// The [ZxCameraDevice.id], if chosen by that.
  final String? id;

  @override
  bool operator ==(Object other) =>
      other is ZxCameraSelector && other.facing == facing && other.id == id;

  @override
  int get hashCode => Object.hash(facing, id);

  @override
  String toString() => 'ZxCameraSelector(${id ?? facing?.name})';
}

/// A frame size to ask for. The camera uses the closest it offers, of the same
/// shape if it can; `ZxCameraState.geometry` tells which.
///
/// In landscape, as cameras name their sizes: one given upright is turned, so
/// `ZxCameraResolution(1080, 1920)` is [fullHd]. Frames are as the sensor
/// delivers them, which is upright on some cameras, such as the front camera
/// of an iPhone 17: there [fullHd] gives frames of 1080 x 1920. Frames and
/// preview always show the same view.
@immutable
final class ZxCameraResolution {
  /// Creates a resolution, of a positive width and height, in landscape.
  const ZxCameraResolution(int width, int height)
    : assert(width > 0 && height > 0, 'the size is positive'),
      width = width >= height ? width : height,
      height = width >= height ? height : width;

  /// 640 x 480.
  static const ZxCameraResolution vga = ZxCameraResolution(640, 480);

  /// 1280 x 720.
  static const ZxCameraResolution hd = ZxCameraResolution(1280, 720);

  /// 1920 x 1080.
  static const ZxCameraResolution fullHd = ZxCameraResolution(1920, 1080);

  /// 3840 x 2160.
  static const ZxCameraResolution uhd = ZxCameraResolution(3840, 2160);

  /// Width in pixels: the longer side.
  final int width;

  /// Height in pixels: the shorter side.
  final int height;

  @override
  bool operator ==(Object other) =>
      other is ZxCameraResolution &&
      other.width == width &&
      other.height == height;

  @override
  int get hashCode => Object.hash(width, height);

  @override
  String toString() => 'ZxCameraResolution(${width}x$height)';
}

/// Frames per second to ask for. The camera uses the closest it offers at the
/// resolution.
@immutable
final class ZxFrameRate {
  /// A steady rate, also in the dark, where the picture gets darker. More than
  /// 0.
  const ZxFrameRate(this.max)
    : min = max,
      assert(max > 0, 'the rate is positive');

  /// Up to [max], and down to [min] in the dark, for a brighter picture. [min]
  /// is more than 0 and not more than [max].
  const ZxFrameRate.range(this.min, this.max)
    : assert(min > 0 && min <= max, 'the rates are positive, and in order');

  /// The fewest frames per second.
  final double min;

  /// The most frames per second.
  final double max;

  @override
  bool operator ==(Object other) =>
      other is ZxFrameRate && other.min == min && other.max == max;

  @override
  int get hashCode => Object.hash(min, max);

  @override
  String toString() =>
      min == max ? 'ZxFrameRate($max)' : 'ZxFrameRate.range($min, $max)';
}

/// When the preview is a mirror image. Frames never are.
enum ZxMirror {
  /// With a front camera, the way people know themselves from a mirror.
  front,

  /// Always.
  always,

  /// Never.
  never,
}
