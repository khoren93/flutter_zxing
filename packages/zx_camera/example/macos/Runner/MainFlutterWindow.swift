import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    // For the tests of stability: the app out of sight, and back. Diagnostics
    // keep the screen and the Mac awake while they run, and wait for a cool
    // Mac.
    FlutterMethodChannel(
      name: "zx_camera_example/screen",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    ).setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "hide":
        NSApp.hide(nil)
        result(nil)
      case "show":
        NSApp.unhide(nil)
        result(nil)
      case "keepOn":
        self?.keepOn(call.arguments as? Bool ?? false)
        result(nil)
      case "heat":
        // On the scale of Android: 0 none, 1 light, 3 severe, 4 critical.
        let heat: Int? =
          switch ProcessInfo.processInfo.thermalState {
          case .nominal: 0
          case .fair: 1
          case .serious: 3
          case .critical: 4
          @unknown default: nil
          }
        result(heat)
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    super.awakeFromNib()
  }

  /// Held while diagnostics run.
  private var awake: NSObjectProtocol?

  private func keepOn(_ on: Bool) {
    if on, awake == nil {
      awake = ProcessInfo.processInfo.beginActivity(
        options: [.idleDisplaySleepDisabled, .idleSystemSleepDisabled],
        reason: "Diagnostics measure the camera.")
    } else if !on, let held = awake {
      ProcessInfo.processInfo.endActivity(held)
      awake = nil
    }
  }
}
