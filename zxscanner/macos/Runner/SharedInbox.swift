import Foundation

/// Pictures and PDFs for the app to read on its shared page, until the Dart
/// side takes them (`takeShared` over `zxscanner/system`,
/// lib/platform/shared_files.dart): the files the Mac opens the app with
/// ("Open With", a drop on the Dock icon), and those the share extension
/// left in the App Group folder (ShareExtension/ShareViewController.swift).
/// Built into both targets.
///
/// The group is `ZXSAppGroup` of Info.plist, empty until the Apple team has
/// it (Runner/Configs/AppGroup.xcconfig): then the extension hands its
/// files over as an "Open With" instead.
final class SharedInbox {
  static let shared = SharedInbox()

  /// What opens the shared page.
  static let link = URL(string: "zxscanner://shared")!

  /// Files the app was opened with: the user's own, read where they are.
  private var opened: [URL] = []

  /// Keeps the files the Mac opened the app with.
  func open(_ files: [URL]) {
    opened.append(contentsOf: files)
  }

  /// `<group>/Shared`, where each share is a folder of its own.
  static var folder: URL? {
    guard let group = Bundle.main.object(forInfoDictionaryKey: "ZXSAppGroup") as? String,
      !group.isEmpty,
      let container = FileManager.default.containerURL(
        forSecurityApplicationGroupIdentifier: group)
    else { return nil }
    return container.appendingPathComponent("Shared", isDirectory: true)
  }

  /// Everything waiting as `{path, name, temporary}`, each once. The
  /// extension's files are moved into the app's temporary folder first;
  /// Dart deletes them once read.
  func take() -> [[String: Any]] {
    var files: [[String: Any]] = opened.map {
      ["path": $0.path, "name": $0.lastPathComponent, "temporary": false]
    }
    opened = []
    guard let folder = SharedInbox.folder else { return files }
    let manager = FileManager.default
    let temp = manager.temporaryDirectory.appendingPathComponent("shared", isDirectory: true)
    let shares =
      (try? manager.contentsOfDirectory(
        at: folder, includingPropertiesForKeys: [.creationDateKey])) ?? []
    // Oldest first, as they were shared.
    for share in shares.sorted(by: { created($0) < created($1) }) {
      let items = (try? manager.contentsOfDirectory(at: share, includingPropertiesForKeys: nil)) ?? []
      for item in items {
        let target = temp.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let file = target.appendingPathComponent(item.lastPathComponent)
        do {
          try manager.createDirectory(at: target, withIntermediateDirectories: true)
          try manager.moveItem(at: item, to: file)
          files.append(["path": file.path, "name": item.lastPathComponent, "temporary": true])
        } catch {
          continue
        }
      }
      try? manager.removeItem(at: share)
    }
    return files
  }

  private func created(_ url: URL) -> Date {
    (try? url.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast
  }
}
