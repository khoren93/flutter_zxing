import AVFoundation
import Carbon.HIToolbox
import Cocoa
import FlutterMacOS
import PDFKit
import ServiceManagement
import UserNotifications

class MainFlutterWindow: NSWindow {
  /// The menu bar item; kept as long as the window.
  private var desktopMenu: DesktopMenu?
  /// The print dialog for the app's PDFs; kept as long as the window.
  private var system: SystemChannel?
  /// Sync's files in iCloud; kept as long as the window.
  private var iCloud: ICloudSyncChannel?

  /// Closing the window leaves the app running in the menu bar.
  var keepsRunning: Bool { desktopMenu?.keepsRunning ?? false }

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

/// The scan sounds the Dart side made (lib/platform/scan_sound_player.dart),
/// each kept in a player that is ready, so a sound starts the moment a code
/// is read.
final class ScanSounds {
  private var players: [String: AVAudioPlayer] = [:]

  func load(_ args: [String: Any]) {
    guard let sounds = args["sounds"] as? [String: FlutterStandardTypedData] else { return }
    for (name, wav) in sounds {
      guard let player = try? AVAudioPlayer(data: wav.data) else { continue }
      player.prepareToPlay()
      players[name] = player
    }
  }

  func play(_ name: String) {
    guard let player = players[name] else { return }
    player.stop()
    player.currentTime = 0
    player.play()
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
  private let sounds = ScanSounds()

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
    case "loadSounds":
      sounds.load(args)
      result(nil)
    case "playSound":
      sounds.play(args["name"] as? String ?? "")
      result(nil)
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
/// notification after a scan from them (board ZxsOsMenuBar); Icon in the
/// menu bar and Open at login (board ZxsSettingsDesktop). The app's Dart
/// side (lib/platform/desktop_menu.dart, lib/platform/login_item.dart) gives
/// the texts, the recent codes and My codes, and does the scans, over the
/// channel `zxscanner/desktop`.
///
/// The window is not visible at launch (MainMenu.xib): it comes forward when
/// the app has finished launching, except at login, where the app starts
/// quietly in the menu bar with no Dock icon (the accessory activation
/// policy) until the window is opened. With the icon on, closing the window
/// takes the Dock icon away again; Open ZXScanner and a click on the Dock
/// icon bring the window back with it.
final class DesktopMenu: NSObject, UNUserNotificationCenterDelegate {
  private let channel: FlutterMethodChannel
  private weak var window: NSWindow?
  private var item: NSStatusItem?
  /// Icon in the menu bar, as the Dart side last sent it (on until then).
  private var iconOn = true
  /// Launched at login: the window stays hidden until the Dart side has
  /// said whether the icon is on (`show`).
  private var startedHidden = false
  private var observers: [NSObjectProtocol] = []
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
    let center = NotificationCenter.default
    observers.append(
      center.addObserver(
        forName: NSApplication.didFinishLaunchingNotification, object: nil, queue: .main
      ) { [weak self] _ in self?.launched() })
    observers.append(
      center.addObserver(forName: NSWindow.willCloseNotification, object: window, queue: .main) {
        [weak self] _ in self?.windowClosing()
      })
  }

  deinit {
    for observer in observers {
      NotificationCenter.default.removeObserver(observer)
    }
    for key in hotKeys {
      UnregisterEventHotKey(key)
    }
    if let handler {
      RemoveEventHandler(handler)
    }
  }

  /// Closing the window keeps the app running: the icon is there.
  var keepsRunning: Bool { item != nil }

  /// Brings [window] forward, with the Dock icon an app with a window has.
  static func bringForward(_ window: NSWindow) {
    if NSApp.activationPolicy() != .regular {
      NSApp.setActivationPolicy(.regular)
    }
    NSApp.activate(ignoringOtherApps: true)
    window.makeKeyAndOrderFront(nil)
  }

  /// At login (an item of Open at login) the app starts without its window
  /// and without a Dock icon; `--autostart` does the same by hand.
  private func launched() {
    let event = NSAppleEventManager.shared().currentAppleEvent
    let atLogin =
      (event?.eventID == AEEventID(kAEOpenApplication)
        && event?.paramDescriptor(forKeyword: AEKeyword(keyAEPropData))?.enumCodeValue
          == OSType(keyAELaunchedAsLogInItem))
      || ProcessInfo.processInfo.arguments.contains("--autostart")
    guard let window else { return }
    if atLogin {
      startedHidden = true
      NSApp.setActivationPolicy(.accessory)
      // Flutter draws only in a window on screen, and the Dart side needs
      // its first frames to show the menu bar item: the window is there,
      // but clear, until `show`.
      window.alphaValue = 0
      window.ignoresMouseEvents = true
      window.orderFrontRegardless()
    } else {
      DesktopMenu.bringForward(window)
    }
  }

  /// The window closes and the app stays in the menu bar: no Dock icon.
  private func windowClosing() {
    if keepsRunning {
      NSApp.setActivationPolicy(.accessory)
    }
  }

  /// Puts the item in the menu bar, or takes it away, as [iconOn] says.
  private func placeIcon() {
    if iconOn, item == nil {
      let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
      let image = NSImage(systemSymbolName: "qrcode.viewfinder", accessibilityDescription: "ZXScanner")
      image?.isTemplate = true
      item.button?.image = image
      self.item = item
      rebuild()
    } else if !iconOn, let item {
      NSStatusBar.system.removeStatusItem(item)
      self.item = nil
    }
  }

  /// `show` replies what the system gave: the item and both keys; the item
  /// is there only while `icon` has it on.
  private func handle(_ call: FlutterMethodCall) -> Any? {
    switch call.method {
    case "show":
      texts = call.arguments as? [String: String] ?? [:]
      if hotKeys.isEmpty && handler == nil {
        registerKeys()
        UNUserNotificationCenter.current().delegate = self
      }
      placeIcon()
      rebuild()
      if startedHidden, let window {
        // Started at login: the clear window goes, and with no icon to
        // open it from, it shows.
        startedHidden = false
        window.orderOut(nil)
        window.alphaValue = 1
        window.ignoresMouseEvents = false
        if item == nil {
          openApp()
        }
      }
      return ["tray": true, "keys": hotKeys.count == 2]
    case "icon":
      iconOn = call.arguments as? Bool ?? true
      if !texts.isEmpty {
        placeIcon()
      }
    case "login":
      return loginStatus()
    case "setLogin":
      setLogin(call.arguments as? Bool ?? false)
      return loginStatus()
    case "loginSettings":
      if #available(macOS 13.0, *) {
        SMAppService.openSystemSettingsLoginItems()
      }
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
    if let window {
      DesktopMenu.bringForward(window)
    }
  }

  // MARK: Open at login

  /// The app itself as a login item (SMAppService, macOS 13 and later; it
  /// works in the sandbox). Before 13 there is none: the row is hidden.
  private func loginStatus() -> [String: Any] {
    guard #available(macOS 13.0, *) else {
      return ["available": false, "state": "off"]
    }
    let state: String
    switch SMAppService.mainApp.status {
    case .enabled: state = "on"
    case .requiresApproval: state = "needsApproval"
    default: state = "off"
    }
    return ["available": true, "state": state]
  }

  private func setLogin(_ on: Bool) {
    guard #available(macOS 13.0, *) else { return }
    do {
      if on {
        try SMAppService.mainApp.register()
      } else {
        try SMAppService.mainApp.unregister()
      }
    } catch {
      // The status read after this tells the Dart side where it stands.
      NSLog("ZXScanner: Open at login: \(error.localizedDescription)")
    }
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
