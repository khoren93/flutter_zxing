import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  /// With Icon in the menu bar on, closing the window leaves the app in the
  /// menu bar, its keys working; off, it quits as the window closes.
  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return !((mainFlutterWindow as? MainFlutterWindow)?.keepsRunning ?? false)
  }

  /// A click on the Dock icon brings the window back.
  override func applicationShouldHandleReopen(
    _ sender: NSApplication, hasVisibleWindows flag: Bool
  ) -> Bool {
    if !flag, let window = mainFlutterWindow {
      DesktopMenu.bringForward(window)
    }
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }

  /// The app's links (zxscanner://scan, zxscanner://history?q=…) from other
  /// apps, the browser or the Dock: the window comes forward on its page.
  /// Pictures and PDFs opened with the app ("Open With", a drop on the Dock
  /// icon) are read on the shared page.
  override func application(_ application: NSApplication, open urls: [URL]) {
    let files = urls.filter(\.isFileURL)
    if !files.isEmpty {
      SharedInbox.shared.open(files)
    }
    EntryLinks.shared.open(
      urls.filter { !$0.isFileURL } + (files.isEmpty ? [] : [SharedInbox.link]))
    if let window = mainFlutterWindow {
      DesktopMenu.bringForward(window)
    }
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
