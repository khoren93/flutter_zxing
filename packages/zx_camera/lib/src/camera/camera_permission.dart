/// Whether the app may use the camera.
enum ZxCameraPermission {
  /// It may.
  granted,

  /// It may not yet: asking the user shows the system's dialog.
  denied,

  /// It may not, and the system does not ask the user again: only the settings
  /// change that, see `ZxCamera.openSettings`. Android tells only after
  /// `ZxCamera.requestPermission`, not on `ZxCamera.checkPermission`.
  blocked,
}
