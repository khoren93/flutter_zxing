import CoreSpotlight
import Flutter
import UniformTypeIdentifiers

/// History in Spotlight, over `zxscanner/spotlight`
/// (lib/platform/system_search.dart). Dart decides what is indexed: nothing
/// while History has its lock on. A tapped result opens
/// `zxscanner://result/<id>`.
final class SpotlightChannel: NSObject, FlutterSceneLifeCycleDelegate {
  /// The domain of History's items, to remove them all at once.
  static let domain = "history"

  private let channel: FlutterMethodChannel
  private let index = CSSearchableIndex.default()

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "zxscanner/spotlight", binaryMessenger: messenger)
    super.init()
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result)
    }
  }

  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    let done: (Error?) -> Void = { error in
      DispatchQueue.main.async { result(error == nil) }
    }
    switch call.method {
    case "supported":
      result(CSSearchableIndex.isIndexingAvailable())
    case "index":
      let items = (args["entries"] as? [[String: Any]] ?? []).compactMap(Self.item)
      if args["replace"] as? Bool ?? false {
        index.deleteSearchableItems(withDomainIdentifiers: [Self.domain]) { [index] error in
          if let error { return done(error) }
          index.indexSearchableItems(items, completionHandler: done)
        }
      } else {
        index.indexSearchableItems(items, completionHandler: done)
      }
    case "remove":
      let ids = args["ids"] as? [String] ?? []
      index.deleteSearchableItems(withIdentifiers: ids, completionHandler: done)
    case "removeAll":
      index.deleteSearchableItems(withDomainIdentifiers: [Self.domain], completionHandler: done)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  /// `{id, title, description, keywords}` as an item of History's domain.
  private static func item(_ entry: [String: Any]) -> CSSearchableItem? {
    guard let id = entry["id"] as? String, !id.isEmpty else { return nil }
    let set = CSSearchableItemAttributeSet(contentType: .text)
    set.title = entry["title"] as? String
    set.contentDescription = entry["description"] as? String
    set.keywords = entry["keywords"] as? [String]
    return CSSearchableItem(
      uniqueIdentifier: id, domainIdentifier: domain, attributeSet: set)
  }

  // MARK: Opening a result

  func scene(
    _ scene: UIScene, willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions?
  ) -> Bool {
    // A result tapped while the app was not running; the launch goes on.
    for activity in connectionOptions?.userActivities ?? [] {
      _ = open(activity)
    }
    return false
  }

  func scene(_ scene: UIScene, continue userActivity: NSUserActivity) -> Bool {
    open(userActivity)
  }

  private func open(_ activity: NSUserActivity) -> Bool {
    guard activity.activityType == CSSearchableItemActionType,
      let id = activity.userInfo?[CSSearchableItemActivityIdentifier] as? String
    else { return false }
    DispatchQueue.main.async { EntryOpener.open(EntryLink.result(id: id)) }
    return true
  }
}
