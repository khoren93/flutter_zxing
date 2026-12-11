import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }

  /// The app's links (zxscanner://scan, zxscanner://history?q=…) from other
  /// apps, the browser or the Dock: the window comes forward on its page.
  override func application(_ application: NSApplication, open urls: [URL]) {
    EntryLinks.shared.open(urls)
    NSApp.activate(ignoringOtherApps: true)
    mainFlutterWindow?.makeKeyAndOrderFront(nil)
  }
}

/// Keeps the links the app is opened with until the Dart side asks for them
/// (`take` over `zxscanner/entry`, lib/platform/entry_links.dart), then
/// sends each new one as it comes (`open`).
final class EntryLinks {
  static let shared = EntryLinks()

  private var channel: FlutterMethodChannel?
  private var pending: [String] = []
  private var ready = false

  func attach(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "zxscanner/entry", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self, call.method == "take" else {
        result(FlutterMethodNotImplemented)
        return
      }
      self.ready = true
      result(self.pending)
      self.pending = []
    }
    self.channel = channel
  }

  func open(_ urls: [URL]) {
    for url in urls where url.scheme?.lowercased() == "zxscanner" {
      if ready, let channel {
        channel.invokeMethod("open", arguments: url.absoluteString)
      } else {
        pending.append(url.absoluteString)
      }
    }
  }
}
