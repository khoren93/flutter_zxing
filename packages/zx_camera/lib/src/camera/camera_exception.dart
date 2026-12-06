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
  /// When the app is in front again and the camera is allowed, as in the
  /// settings, the camera does what it was asked for by itself.
  permissionDenied,

  /// There is no such camera.
  notFound,

  /// The camera was disconnected, or the system shut it down, while it was
  /// being opened. One that was open waits for it instead, as
  /// `ZxCameraInterruption.disconnected`.
  disconnected,

  /// The platform or the camera cannot do what was asked.
  unsupported,

  /// The camera is not open.
  notOpen,

  /// Anything else; see [ZxCameraException.message].
  failed,
}
