import Foundation

/// What the app leaves for its widgets (Widgets/) in a folder of the App
/// Group: `shelf.json`, written by Dart (lib/platform/home_widgets.dart),
/// and a PNG of each code drawn, named by its id. Built into the app and the
/// widget extension.
///
/// The group is `ZXSAppGroup` of Info.plist, empty until the Apple team has
/// it (Flutter/AppGroup.xcconfig): then there is no shelf, and the widgets
/// that show codes show a way into the app instead. My codes are not History,
/// so the History lock leaves them here, as the app opens them without it.
struct WidgetShelf: Decodable {
  /// One of My codes.
  struct Code: Decodable, Hashable {
    let id: String
    let title: String
    /// The app's kind of content: `url`, `wifi`, `contact`…
    let kind: String
    /// The library's name of the format, such as `qrCode`.
    let format: String?
    /// What the code holds; never shown, as it may be a password.
    let text: String?
    /// The PNG's file name in the folder, when Dart drew the code.
    let picture: String?
  }

  /// The code of the small widget: the first of My codes.
  let favourite: Code?

  /// My codes in their order; the first few.
  let mine: [Code]

  /// `<group>/Widgets`.
  static var folder: URL? {
    guard let group = Bundle.main.object(forInfoDictionaryKey: "ZXSAppGroup") as? String,
      !group.isEmpty,
      let container = FileManager.default.containerURL(
        forSecurityApplicationGroupIdentifier: group)
    else { return nil }
    return container.appendingPathComponent("Widgets", isDirectory: true)
  }

  static var file: URL? { folder?.appendingPathComponent("shelf.json") }

  /// The shelf the app left; `nil` without a group or while it is empty.
  static func read() -> WidgetShelf? {
    guard let file, let data = try? Data(contentsOf: file) else { return nil }
    return try? JSONDecoder().decode(WidgetShelf.self, from: data)
  }

  /// The picture of [code], when there is one.
  static func picture(of code: Code) -> Data? {
    guard let name = code.picture, let folder, !name.contains("/") else { return nil }
    return try? Data(contentsOf: folder.appendingPathComponent(name))
  }

  /// The kind widgets register under, to reload them.
  static let scanKind = "com.markosyan.zxscanner.Scan"
  static let favouriteKind = "com.markosyan.zxscanner.MyCode"
  static let mineKind = "com.markosyan.zxscanner.MyCodes"
}
