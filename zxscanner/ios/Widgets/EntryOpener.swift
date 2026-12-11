import Foundation

/// The widget extension's side of [EntryOpener]: the Scan control's intent
/// opens the app and runs there (openAppWhenRun), so this is never called.
enum EntryOpener {
  @MainActor
  static func open(_ link: URL) {}
}
