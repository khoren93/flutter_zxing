import Flutter
import WidgetKit

/// The app's side of the widgets' data, over `zxscanner/widgets`
/// (lib/platform/system_widgets.dart): `update` puts the shelf and the
/// pictures of the codes into the App Group folder ([WidgetShelf]), `clear`
/// empties it; both reload the widgets. Without the group both answer false.
final class WidgetsChannel {
  private let channel: FlutterMethodChannel

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "zxscanner/widgets", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result)
    }
  }

  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "supported":
      result(WidgetShelf.folder != nil)
    case "update":
      let shelf = args["shelf"] as? String ?? ""
      let pictures = args["pictures"] as? [String: FlutterStandardTypedData] ?? [:]
      result(update(shelf: shelf, pictures: pictures.mapValues { $0.data }))
    case "clear":
      result(clear())
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func update(shelf: String, pictures: [String: Data]) -> Bool {
    guard let folder = WidgetShelf.folder, let file = WidgetShelf.file,
      let data = shelf.data(using: .utf8)
    else { return false }
    let manager = FileManager.default
    do {
      try manager.createDirectory(at: folder, withIntermediateDirectories: true)
      var kept: Set<String> = ["shelf.json"]
      for (name, png) in pictures where Self.isPlainName(name) {
        try png.write(to: folder.appendingPathComponent(name), options: .atomic)
        kept.insert(name)
      }
      try data.write(to: file, options: .atomic)
      // Pictures of codes no longer on the shelf go.
      for old in (try? manager.contentsOfDirectory(atPath: folder.path)) ?? []
      where !kept.contains(old) {
        try? manager.removeItem(at: folder.appendingPathComponent(old))
      }
    } catch {
      return false
    }
    reload()
    return true
  }

  private func clear() -> Bool {
    guard let folder = WidgetShelf.folder else { return false }
    try? FileManager.default.removeItem(at: folder)
    reload()
    return true
  }

  private func reload() {
    WidgetCenter.shared.reloadAllTimelines()
  }

  /// A file name of the folder, never a path out of it.
  private static func isPlainName(_ name: String) -> Bool {
    !name.isEmpty && !name.contains("/") && !name.hasPrefix(".")
  }
}
