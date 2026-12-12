import AVFoundation
import Contacts
import ContactsUI
import EventKit
import EventKitUI
import Flutter
import NetworkExtension
import Photos
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  /// The system's screens for the app's actions; kept as long as the app.
  private var system: SystemChannel?

  /// The widgets' data and History in Spotlight; kept as long as the app.
  private var widgets: WidgetsChannel?
  private var spotlight: SpotlightChannel?

  /// Sync's files in iCloud; kept as long as the app.
  private var iCloud: ICloudSyncChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "ZxsSystemChannel") {
      system = SystemChannel(messenger: registrar.messenger())
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "ZxsWidgetsChannel") {
      widgets = WidgetsChannel(messenger: registrar.messenger())
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "ZxsSpotlightChannel") {
      let channel = SpotlightChannel(messenger: registrar.messenger())
      // Told of the Spotlight results the user taps.
      registrar.addSceneDelegate(channel)
      spotlight = channel
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "ZxsICloudSyncChannel") {
      iCloud = ICloudSyncChannel(messenger: registrar.messenger())
    }
  }
}

/// The scan sounds the Dart side made (lib/platform/scan_sound_player.dart),
/// each kept in a player that is ready, so a sound starts the moment a code
/// is read. The ambient session: the silent switch mutes
/// them and music from other apps goes on.
final class ScanSounds {
  private var players: [String: AVAudioPlayer] = [:]

  func load(_ args: [String: Any]) {
    try? AVAudioSession.sharedInstance().setCategory(.ambient)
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

/// The system's own screens for what the app does with a code, over the
/// channel `zxscanner/system` (lib/platform/system_actions.dart): the
/// new-contact and new-event screens, joining Wi‑Fi, the photo library, the
/// print dialog and the screen's brightness; and the files the share
/// extension left ([SharedInbox]). Answers are "done",
/// "cancelled" or "failed" (Wi‑Fi: "joined", "cancelled", "failed").
final class SystemChannel: NSObject, CNContactViewControllerDelegate,
  EKEventEditViewDelegate
{
  private let channel: FlutterMethodChannel
  private let eventStore = EKEventStore()
  private let sounds = ScanSounds()

  /// The answer for the contact or event screen while it is open.
  private var pending: FlutterResult?

  /// The brightness before the app raised it, while it is raised.
  private var savedBrightness: CGFloat?

  /// Whether the app switcher's picture of the app is covered: while
  /// History is locked.
  private var hideInSwitcher = false

  /// What covers the app while it is away and [hideInSwitcher].
  private var cover: UIView?

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "zxscanner/system", binaryMessenger: messenger)
    super.init()
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result)
    }
    // The raised brightness is the app's own: given back while it is away.
    NotificationCenter.default.addObserver(
      self, selector: #selector(away), name: UIApplication.willResignActiveNotification,
      object: nil)
    NotificationCenter.default.addObserver(
      self, selector: #selector(back), name: UIApplication.didBecomeActiveNotification,
      object: nil)
  }

  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "abilities":
      result(["wifi": canJoinWifi, "esim": canAddEsim])
    case "joinWifi":
      joinWifi(args, result)
    case "addContact":
      addContact(args["vCard"] as? String ?? "", result)
    case "addEvent":
      addEvent(args, result)
    case "brightness":
      setBrightness(raise: args["raise"] as? Bool ?? false)
      result(nil)
    case "saveToPhotos":
      saveToPhotos(args, result)
    case "photosAccess":
      result(photosAccess())
    case "printPdf":
      printPdf(args, result)
    case "takeShared":
      result(SharedInbox.take())
    case "loadSounds":
      sounds.load(args)
      result(nil)
    case "playSound":
      sounds.play(args["name"] as? String ?? "")
      result(nil)
    case "hideInSwitcher":
      hideInSwitcher = args["hide"] as? Bool ?? false
      if !hideInSwitcher { uncover() }
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func finish(_ answer: String) {
    pending?(answer)
    pending = nil
  }

  /// The screen on top, to present the system's screens over.
  private func top() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let windows = scenes.flatMap { $0.windows }
    var controller = (windows.first { $0.isKeyWindow } ?? windows.first)?.rootViewController
    while let presented = controller?.presentedViewController {
      controller = presented
    }
    return controller
  }

  // MARK: Wi‑Fi

  /// Joining needs the Hotspot Configuration capability of the Apple team:
  /// the build says whether it has it (ios/Flutter/Hotspot.xcconfig). The
  /// simulator joins nothing.
  private var canJoinWifi: Bool {
    #if targetEnvironment(simulator)
      return false
    #else
      return Bundle.main.object(forInfoDictionaryKey: "ZXSHotspotConfiguration") as? String
        == "YES"
    #endif
  }

  /// The system asks "Join this network?" and joins it.
  private func joinWifi(_ args: [String: Any], _ result: @escaping FlutterResult) {
    let ssid = args["ssid"] as? String ?? ""
    let password = args["password"] as? String ?? ""
    let configuration: NEHotspotConfiguration
    switch args["security"] as? String {
    case "none":
      configuration = NEHotspotConfiguration(ssid: ssid)
    case "wep":
      configuration = NEHotspotConfiguration(ssid: ssid, passphrase: password, isWEP: true)
    default:
      configuration = NEHotspotConfiguration(ssid: ssid, passphrase: password, isWEP: false)
    }
    configuration.hidden = args["hidden"] as? Bool ?? false
    configuration.joinOnce = false
    NEHotspotConfigurationManager.shared.apply(configuration) { error in
      let answer: String
      if let error = error as NSError? {
        switch error.domain == NEHotspotConfigurationErrorDomain
          ? NEHotspotConfigurationError(rawValue: error.code) : nil
        {
        case .alreadyAssociated?: answer = "joined"
        case .userDenied?: answer = "cancelled"
        default: answer = "failed"
        }
      } else {
        answer = "joined"
      }
      DispatchQueue.main.async { result(answer) }
    }
  }

  // MARK: eSIM

  /// Apple's eSIM setup link opens from iOS 17.4, on iPhones.
  private var canAddEsim: Bool {
    if #available(iOS 17.4, *) {
      return UIDevice.current.userInterfaceIdiom == .phone
    }
    return false
  }

  // MARK: Contacts and events

  /// The new-contact screen of Contacts with the card read; nothing is
  /// saved until the user taps Done.
  private func addContact(_ vCard: String, _ result: @escaping FlutterResult) {
    guard let data = vCard.data(using: .utf8),
      let contact = (try? CNContactVCardSerialization.contacts(with: data))?.first,
      let top = top()
    else {
      result("failed")
      return
    }
    let controller = CNContactViewController(forNewContact: contact)
    controller.contactStore = CNContactStore()
    controller.delegate = self
    finish("cancelled")
    pending = result
    top.present(UINavigationController(rootViewController: controller), animated: true)
  }

  func contactViewController(
    _ viewController: CNContactViewController, didCompleteWith contact: CNContact?
  ) {
    viewController.dismiss(animated: true)
    finish(contact == nil ? "cancelled" : "done")
  }

  /// The new-event screen of Calendar. From iOS 17 it runs outside the app
  /// and needs no access to the calendars; before, the system asks once.
  private func addEvent(_ args: [String: Any], _ result: @escaping FlutterResult) {
    let present = { [weak self] in
      guard let self, let top = self.top() else {
        result("failed")
        return
      }
      let event = EKEvent(eventStore: self.eventStore)
      event.title = args["title"] as? String ?? ""
      let start = (args["start"] as? NSNumber)?.doubleValue ?? Date().timeIntervalSince1970 * 1000
      let end = (args["end"] as? NSNumber)?.doubleValue ?? start + 3_600_000
      event.startDate = Date(timeIntervalSince1970: start / 1000)
      event.endDate = Date(timeIntervalSince1970: end / 1000)
      event.isAllDay = args["allDay"] as? Bool ?? false
      event.location = args["location"] as? String
      event.notes = args["notes"] as? String
      let controller = EKEventEditViewController()
      controller.eventStore = self.eventStore
      controller.event = event
      controller.editViewDelegate = self
      self.finish("cancelled")
      self.pending = result
      top.present(controller, animated: true)
    }
    if #available(iOS 17.0, *) {
      present()
    } else {
      eventStore.requestAccess(to: .event) { granted, _ in
        DispatchQueue.main.async {
          if granted { present() } else { result("cancelled") }
        }
      }
    }
  }

  func eventEditViewController(
    _ controller: EKEventEditViewController, didCompleteWith action: EKEventEditViewAction
  ) {
    controller.dismiss(animated: true)
    finish(action == .saved ? "done" : "cancelled")
  }

  // MARK: Brightness

  private var screen: UIScreen {
    top()?.view.window?.windowScene?.screen ?? UIScreen.main
  }

  private func setBrightness(raise: Bool) {
    if raise {
      if savedBrightness == nil {
        savedBrightness = screen.brightness
      }
      screen.brightness = 1
    } else if let saved = savedBrightness {
      screen.brightness = saved
      savedBrightness = nil
    }
  }

  @objc private func away() {
    if let saved = savedBrightness {
      screen.brightness = saved
    }
    // The system takes the switcher's picture after this: covered first.
    if hideInSwitcher, cover == nil, let window = keyWindow() {
      let blur = UIVisualEffectView(effect: UIBlurEffect(style: .systemMaterial))
      blur.frame = window.bounds
      blur.autoresizingMask = [.flexibleWidth, .flexibleHeight]
      window.addSubview(blur)
      cover = blur
    }
  }

  @objc private func back() {
    if savedBrightness != nil {
      savedBrightness = screen.brightness
      screen.brightness = 1
    }
    uncover()
  }

  private func uncover() {
    cover?.removeFromSuperview()
    cover = nil
  }

  private func keyWindow() -> UIWindow? {
    let windows = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
    return windows.first { $0.isKeyWindow } ?? windows.first
  }

  // MARK: Photos and printing

  /// Adds the picture to the photo library; the system asks once for
  /// adding only, never for reading the library.
  private func saveToPhotos(_ args: [String: Any], _ result: @escaping FlutterResult) {
    guard let data = (args["bytes"] as? FlutterStandardTypedData)?.data else {
      result("failed")
      return
    }
    let name = args["name"] as? String ?? "code.png"
    PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
      guard status == .authorized || status == .limited else {
        DispatchQueue.main.async { result("denied") }
        return
      }
      PHPhotoLibrary.shared().performChanges({
        let options = PHAssetResourceCreationOptions()
        options.originalFilename = name
        PHAssetCreationRequest.forAsset().addResource(with: .photo, data: data, options: options)
      }) { saved, _ in
        DispatchQueue.main.async { result(saved ? "done" : "failed") }
      }
    }
  }

  /// Whether codes may be added to the photo library, read without asking:
  /// "allowed", "notAsked" or "notAllowed". Picking photos needs no access.
  private func photosAccess() -> String {
    switch PHPhotoLibrary.authorizationStatus(for: .addOnly) {
    case .authorized, .limited: return "allowed"
    case .notDetermined: return "notAsked"
    default: return "notAllowed"
    }
  }

  /// The system's print dialog with the PDF.
  private func printPdf(_ args: [String: Any], _ result: @escaping FlutterResult) {
    guard UIPrintInteractionController.isPrintingAvailable,
      let data = (args["bytes"] as? FlutterStandardTypedData)?.data
    else {
      result("failed")
      return
    }
    let info = UIPrintInfo(dictionary: nil)
    info.outputType = .general
    info.jobName = args["name"] as? String ?? "ZXScanner"
    let controller = UIPrintInteractionController.shared
    controller.printInfo = info
    controller.printingItem = data
    let done: UIPrintInteractionController.CompletionHandler = { _, completed, _ in
      result(completed ? "done" : "cancelled")
    }
    if UIDevice.current.userInterfaceIdiom == .pad, let view = top()?.view {
      controller.present(
        from: CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1), in: view,
        animated: true, completionHandler: done)
    } else {
      controller.present(animated: true, completionHandler: done)
    }
  }
}
