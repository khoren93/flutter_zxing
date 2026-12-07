import 'dart:typed_data';

import 'package:meta/meta.dart';

import '../camera/camera.dart';
import 'frame_geometry.dart';

/// What a native processor, or one in WebAssembly, sent with `emit`.
@immutable
final class ZxNativeResult {
  /// Creates a result.
  const ZxNativeResult({
    required this.bytes,
    required this.geometry,
    this.time = Duration.zero,
    this.sequence = 0,
  });

  /// The data.
  final Uint8List bytes;

  /// Size of the frame it was sent for, and how it is shown.
  final ZxFrameGeometry geometry;

  /// When the frame was captured, on the clock of [ZxCamera.now].
  final Duration time;

  /// Number of the frame.
  final int sequence;

  @override
  String toString() =>
      'ZxNativeResult(${bytes.length} bytes, frame $sequence at $time, '
      '$geometry)';
}

/// An error that a native processor, or one in WebAssembly, reported with
/// `fail`.
@immutable
final class ZxNativeException implements Exception {
  /// Creates an exception.
  const ZxNativeException(this.message);

  /// What the processor said.
  final String message;

  @override
  bool operator ==(Object other) =>
      other is ZxNativeException && other.message == message;

  @override
  int get hashCode => message.hashCode;

  @override
  String toString() => 'ZxNativeException: $message';
}
