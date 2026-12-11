import Foundation

/// The app's links (`zxscanner://…`, lib/app/entry_links.dart) that the
/// system's ways in open: App Shortcuts, Siri, the Action button, the
/// control, the widgets and Spotlight. Built into the app and the widget
/// extension.
enum EntryLink {
  static let scan = URL(string: "zxscanner://scan")!
  static let photos = URL(string: "zxscanner://scan/photo")!
  static let paste = URL(string: "zxscanner://scan/paste")!
  static let create = URL(string: "zxscanner://create")!
  static let kinds = URL(string: "zxscanner://create/kinds")!
  static let mine = URL(string: "zxscanner://mine")!

  /// History, searching for [words] when there are any.
  static func history(search words: String? = nil) -> URL {
    var link = URLComponents(string: "zxscanner://history")!
    let words = words?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    if !words.isEmpty {
      link.queryItems = [URLQueryItem(name: "q", value: words)]
    }
    return link.url!
  }

  /// The form of the kind [name], such as `wifi`.
  static func create(kind name: String) -> URL {
    URL(string: "zxscanner://create/\(name)") ?? create
  }

  /// One of My codes, full screen.
  static func mine(id: String) -> URL {
    URL(string: "zxscanner://mine/\(id)") ?? mine
  }

  /// A code of History.
  static func result(id: String) -> URL {
    URL(string: "zxscanner://result/\(id)") ?? history()
  }
}
