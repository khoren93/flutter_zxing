import Carbon.HIToolbox
import Cocoa
import FlutterMacOS
import PDFKit
import UserNotifications

class MainFlutterWindow: NSWindow {
  /// The menu bar item; kept as long as the window.
  private var desktopMenu: DesktopMenu?
  /// The print dialog for the app's PDFs; kept as long as the window.
  private var system: SystemChannel?
  /// Sync's files in iCloud; kept as long as the window.
  private var iCloud: ICloudSyncChannel?

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)
    desktopMenu = DesktopMenu(
      messenger: flutterViewController.engine.binaryMessenger, window: self)
    system = SystemChannel(messenger: flutterViewController.engine.binaryMessenger, window: self)
    iCloud = ICloudSyncChannel(messenger: flutterViewController.engine.binaryMessenger)
    EntryLinks.shared.attach(messenger: flutterViewController.engine.binaryMessenger)

    super.awakeFromNib()
  }
}

/// The Mac's part of the channel `zxscanner/system`
/// (lib/platform/system_actions.dart): the print dialog for a PDF, as a
/// sheet on the window, and the files shared to the app ([SharedInbox]).
/// Contacts and events go to their apps as files from the Dart side; the
/// Mac joins no Wi‑Fi and adds no eSIM for the app.
final class SystemChannel: NSObject {
  private let channel: FlutterMethodChannel
  private weak var window: NSWindow?

  init(messenger: FlutterBinaryMessenger, window: NSWindow) {
    channel = FlutterMethodChannel(name: "zxscanner/system", binaryMessenger: messenger)
    self.window = window
    super.init()
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result)
    }
  }

  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "abilities":
      result(["wifi": false, "esim": false])
    case "printPdf":
      printPdf(args, result)
    case "takeShared":
      result(SharedInbox.shared.take())
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func printPdf(_ args: [String: Any], _ result: @escaping FlutterResult) {
    guard let data = (args["bytes"] as? FlutterStandardTypedData)?.data,
      let document = PDFDocument(data: data),
      let operation = document.printOperation(
        for: NSPrintInfo.shared, scalingMode: .pageScaleNone, autoRotate: true)
    else {
      result("failed")
      return
    }
    operation.jobTitle = args["name"] as? String
    operation.showsPrintPanel = true
    operation.showsProgressPanel = true
    if let window {
      operation.runModal(
        for: window, delegate: nil, didRun: nil, contextInfo: nil)
      result("done")
    } else {
      result(operation.run() ? "done" : "cancelled")
    }
  }
}

/// The item in the menu bar with the system-wide keys ⌥⌘S and ⌥⌘V, and the
/// notification after a scan from them (board ZxsOsMenuBar). The app's Dart
/// side (lib/platform/desktop_menu.dart) gives the texts, the recent codes
/// and My codes, and does the scans, over the channel `zxscanner/desktop`.
final class DesktopMenu: NSObject, UNUserNotificationCenterDelegate {
  private let channel: FlutterMethodChannel
  private weak var window: NSWindow?
  private var item: NSStatusItem?
  private var texts: [String: String] = [:]
  private var recent: [[String: String]] = []
  /// My codes, in their order: the id opened and the title shown.
  private var mine: [[String: String]] = []
  private var hotKeys: [EventHotKeyRef] = []
  private var handler: EventHandlerRef?

  private static let keySignature: OSType = 0x5A58_534B  // "ZXSK"

  init(messenger: FlutterBinaryMessenger, window: NSWindow) {
    channel = FlutterMethodChannel(name: "zxscanner/desktop", binaryMessenger: messenger)
    self.window = window
    super.init()
    channel.setMethodCallHandler { [weak self] call, result in
      result(self?.handle(call))
    }
  }

  deinit {
    for key in hotKeys {
      UnregisterEventHotKey(key)
    }
    if let handler {
      RemoveEventHandler(handler)
    }
  }

  /// `show` replies what the system gave: the item and both keys.
  private func handle(_ call: FlutterMethodCall) -> Any? {
    switch call.method {
    case "show":
      texts = call.arguments as? [String: String] ?? [:]
      if item == nil {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let image = NSImage(systemSymbolName: "qrcode.viewfinder", accessibilityDescription: "ZXScanner")
        image?.isTemplate = true
        item.button?.image = image
        self.item = item
        registerKeys()
        UNUserNotificationCenter.current().delegate = self
      }
      rebuild()
      return ["tray": item != nil, "keys": hotKeys.count == 2]
    case "recent":
      recent = call.arguments as? [[String: String]] ?? []
      rebuild()
    case "mine":
      mine = call.arguments as? [[String: String]] ?? []
      rebuild()
    case "notify":
      let args = call.arguments as? [String: Any] ?? [:]
      notify(
        title: args["title"] as? String ?? "", body: args["body"] as? String ?? "",
        id: args["id"] as? String)
    default:
      break
    }
    return nil
  }

  private func rebuild() {
    let menu = NSMenu()
    func add(
      _ key: String, _ action: Selector, _ keys: String = "",
      _ mask: NSEvent.ModifierFlags = [.command, .option]
    ) {
      let entry = NSMenuItem(title: texts[key] ?? key, action: action, keyEquivalent: keys)
      entry.keyEquivalentModifierMask = mask
      entry.target = self
      menu.addItem(entry)
    }
    add("scanArea", #selector(scanArea), "s")
    add("readClipboard", #selector(readClipboard), "v")
    add("webcam", #selector(webcam))
    if !recent.isEmpty {
      menu.addItem(.separator())
      if let heading = texts["recent"] {
        // No action: shown greyed, as a heading.
        menu.addItem(NSMenuItem(title: heading, action: nil, keyEquivalent: ""))
      }
      for (index, code) in recent.enumerated() {
        let entry = NSMenuItem(
          title: code["title"] ?? "", action: #selector(copyRecent(_:)), keyEquivalent: "")
        entry.tag = index
        entry.target = self
        menu.addItem(entry)
      }
    }
    menu.addItem(.separator())
    if !mine.isEmpty {
      let codes = NSMenu()
      for (index, code) in mine.enumerated() {
        let entry = NSMenuItem(
          title: code["title"] ?? "", action: #selector(openMine(_:)), keyEquivalent: "")
        entry.tag = index
        entry.target = self
        codes.addItem(entry)
      }
      let entry = NSMenuItem(title: texts["myCodes"] ?? "myCodes", action: nil, keyEquivalent: "")
      entry.submenu = codes
      menu.addItem(entry)
    }
    add("open", #selector(openApp))
    add("settings", #selector(settings), ",", [.command])
    menu.addItem(.separator())
    add("quit", #selector(quit), "q", [.command])
    item?.menu = menu
  }

  @objc private func scanArea() { channel.invokeMethod("command", arguments: "screenArea") }

  @objc private func readClipboard() { channel.invokeMethod("command", arguments: "clipboard") }

  @objc private func webcam() {
    openApp()
    channel.invokeMethod("command", arguments: "webcam")
  }

  @objc private func settings() {
    openApp()
    channel.invokeMethod("command", arguments: "settings")
  }

  @objc private func copyRecent(_ sender: NSMenuItem) {
    guard sender.tag < recent.count, let text = recent[sender.tag]["text"] else { return }
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString(text, forType: .string)
  }

  /// Opens one of My codes full screen in the window.
  @objc private func openMine(_ sender: NSMenuItem) {
    guard sender.tag < mine.count, let id = mine[sender.tag]["id"] else { return }
    openApp()
    channel.invokeMethod("openMine", arguments: id)
  }

  @objc private func openApp() {
    NSApp.activate(ignoringOtherApps: true)
    window?.makeKeyAndOrderFront(nil)
  }

  @objc private func quit() { NSApp.terminate(nil) }

  // MARK: System-wide keys

  /// ⌥⌘S and ⌥⌘V over any app. Carbon's hot keys need no permission.
  private func registerKeys() {
    var spec = EventTypeSpec(
      eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
    let me = Unmanaged.passUnretained(self).toOpaque()
    InstallEventHandler(
      GetApplicationEventTarget(),
      { _, event, data in
        guard let event, let data else { return noErr }
        var id = EventHotKeyID()
        GetEventParameter(
          event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
          MemoryLayout<EventHotKeyID>.size, nil, &id)
        let menu = Unmanaged<DesktopMenu>.fromOpaque(data).takeUnretainedValue()
        menu.channel.invokeMethod("command", arguments: id.id == 1 ? "screenArea" : "clipboard")
        return noErr
      }, 1, &spec, me, &handler)
    for (id, key) in [(UInt32(1), kVK_ANSI_S), (UInt32(2), kVK_ANSI_V)] {
      var ref: EventHotKeyRef?
      let status = RegisterEventHotKey(
        UInt32(key), UInt32(cmdKey | optionKey),
        EventHotKeyID(signature: DesktopMenu.keySignature, id: id), GetApplicationEventTarget(), 0,
        &ref)
      if status == noErr, let ref {
        hotKeys.append(ref)
      }
    }
  }

  // MARK: Notifications

  private func notify(title: String, body: String, id: String?) {
    let center = UNUserNotificationCenter.current()
    center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
      guard granted else { return }
      let content = UNMutableNotificationContent()
      content.title = title
      content.body = body
      if let id {
        content.userInfo = ["id": id]
      }
      center.add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
    }
  }

  /// Shown also while the app is in front.
  func userNotificationCenter(
    _ center: UNUserNotificationCenter, willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    completionHandler([.banner])
  }

  /// A click opens the code in the app.
  func userNotificationCenter(
    _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    let id = response.notification.request.content.userInfo["id"] as? String
    DispatchQueue.main.async {
      self.openApp()
      if let id {
        self.channel.invokeMethod("open", arguments: id)
      }
    }
    completionHandler()
  }
}
