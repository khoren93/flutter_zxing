import 'package:meta/meta.dart';

/// An error of the camera.
@immutable
final class ZxCameraException implements Exception {
  /// Creates an exception.
  const ZxCameraException(this.code, [this.message]);

  /// What went wrong.
  final ZxCameraErrorCode code;

  /// What the platform says about it, for logs: not meant for users.
  final String? message;

  @override
  bool operator ==(Object other) =>
      other is ZxCameraException &&
      other.code == code &&
      other.message == message;

  @override
  int get hashCode => Object.hash(code, message);

  @override
  String toString() => message == null
      ? 'ZxCameraException(${code.name})'
      : 'ZxCameraException(${code.name}): $message';
}

/// What went wrong with a camera. More may be added: handle those you do not
/// know with `_`.
enum ZxCameraErrorCode {
  /// The user, or a policy of the device, does not let the app use the camera.
  permissionDenied,

  /// There is no such camera.
  notFound,

  /// The camera was disconnected, or the system shut it down.
  disconnected,

  /// The platform or the camera cannot do what was asked.
  unsupported,

  /// The camera is not open.
  notOpen,

  /// Anything else; see [ZxCameraException.message].
  failed,
}
