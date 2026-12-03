import AVFoundation

#if os(iOS)
  import UIKit
#else
  import AppKit
#endif

/// Whether the app may use the camera.
enum Permission {
  static func check() -> PermissionMessage {
    switch AVCaptureDevice.authorizationStatus(for: .video) {
    case .authorized: return .granted
    case .notDetermined: return .denied
    default: return .blocked
    }
  }

  static func request() async throws -> PermissionMessage {
    // The system ends an app that asks without it.
    guard Bundle.main.object(forInfoDictionaryKey: "NSCameraUsageDescription") != nil else {
      throw CameraError(.failed, "NSCameraUsageDescription is missing in Info.plist.")
    }
    _ = await AVCaptureDevice.requestAccess(for: .video)
    return check()
  }

  @MainActor
  static func openSettings() async throws {
    #if os(iOS)
      let opened = await UIApplication.shared.open(URL(string: UIApplication.openSettingsURLString)!)
    #else
      let opened = NSWorkspace.shared.open(
        URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera")!)
    #endif
    if !opened {
      throw CameraError(.failed, "The settings could not be opened.")
    }
  }
}
