import 'package:flutter/foundation.dart';

/// Where a camera looks.
enum ZxCameraFacing {
  /// Away from the user.
  back,

  /// At the user.
  front,

  /// Anywhere: a webcam, or a camera connected to the device.
  external,
}

/// A camera of the device and what it can do.
///
/// Where several lenses work as one camera, as on iPhones, they are one device
/// and the zoom switches between them.
///
/// The limits of a device from `ZxCamera.devices` are those of its best mode;
/// the limits in `ZxCameraState.device` those of the mode it was opened in.
@immutable
final class ZxCameraDevice {
  /// Creates a device.
  const ZxCameraDevice({
    required this.id,
    required this.name,
    required this.facing,
    this.modes = const [],
    this.minZoom = 1,
    this.maxZoom = 1,
    this.lensZooms = const [1],
    this.hasTorch = false,
    this.canFocus = false,
    this.canLockFocus = false,
    this.minExposureOffset = 0,
    this.maxExposureOffset = 0,
  });

  /// The platform's identifier, the same every time the app runs.
  final String id;

  /// The platform's name for it.
  final String name;

  /// Where it looks.
  final ZxCameraFacing facing;

  /// The frame sizes and rates it offers.
  final List<ZxCameraMode> modes;

  /// The smallest zoom: less than 1 with an ultra-wide lens.
  final double minZoom;

  /// The largest zoom. 1 is the main lens's whole view.
  final double maxZoom;

  /// The zooms at which a lens shows its whole view, for zoom buttons: for
  /// example 0.5, 1 and 4. Just 1 where the platform does not tell.
  final List<double> lensZooms;

  /// Whether it has a torch.
  final bool hasTorch;

  /// Whether it can focus on a point.
  final bool canFocus;

  /// Whether it can hold focus and exposure on a point, whatever the scene
  /// does: `ZxCamera.focusAt` with `lock: true`.
  final bool canLockFocus;

  /// The darkest exposure compensation, in EV.
  final double minExposureOffset;

  /// The brightest exposure compensation, in EV.
  final double maxExposureOffset;

  @override
  bool operator ==(Object other) =>
      other is ZxCameraDevice &&
      other.id == id &&
      other.name == name &&
      other.facing == facing &&
      listEquals(other.modes, modes) &&
      other.minZoom == minZoom &&
      other.maxZoom == maxZoom &&
      listEquals(other.lensZooms, lensZooms) &&
      other.hasTorch == hasTorch &&
      other.canFocus == canFocus &&
      other.canLockFocus == canLockFocus &&
      other.minExposureOffset == minExposureOffset &&
      other.maxExposureOffset == maxExposureOffset;

  @override
  int get hashCode => Object.hash(id, name, facing);

  @override
  String toString() => 'ZxCameraDevice($name, ${facing.name})';
}

/// A frame size a camera offers, and how many frames a second.
@immutable
final class ZxCameraMode {
  /// Creates a mode.
  const ZxCameraMode({
    required this.width,
    required this.height,
    required this.minFrameRate,
    required this.maxFrameRate,
  });

  /// Width in pixels, as the platform names the size: usually the longer side.
  /// A camera with an upright sensor, such as the front camera of an iPhone
  /// 17, delivers frames of this mode turned: `ZxCameraState.geometry` tells
  /// their size.
  final int width;

  /// Height in pixels, as the platform names the size.
  final int height;

  /// The fewest frames per second.
  final double minFrameRate;

  /// The most frames per second.
  final double maxFrameRate;

  @override
  bool operator ==(Object other) =>
      other is ZxCameraMode &&
      other.width == width &&
      other.height == height &&
      other.minFrameRate == minFrameRate &&
      other.maxFrameRate == maxFrameRate;

  @override
  int get hashCode => Object.hash(width, height, minFrameRate, maxFrameRate);

  @override
  String toString() =>
      'ZxCameraMode(${width}x$height, $minFrameRate-$maxFrameRate fps)';
}
