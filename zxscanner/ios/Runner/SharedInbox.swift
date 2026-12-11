import Foundation

/// The folder of the App Group where the share extension leaves pictures
/// and PDFs for the app (ShareExtension/ShareViewController.swift), and the
/// app's side of it: `takeShared` over `zxscanner/system`
/// (lib/platform/shared_files.dart). Built into both targets.
///
/// The group is `ZXSAppGroup` of Info.plist, empty until the Apple team has
/// it (Flutter/AppGroup.xcconfig): then there is no folder and nothing to
/// share.
enum SharedInbox {
  /// What the extension opens once the files are in place.
  static let link = URL(string: "zxscanner://shared")!

  /// `<group>/Shared`, where each share is a folder of its own.
  static var folder: URL? {
    guard let group = Bundle.main.object(forInfoDictionaryKey: "ZXSAppGroup") as? String,
      !group.isEmpty,
      let container = FileManager.default.containerURL(
        forSecurityApplicationGroupIdentifier: group)
    else { return nil }
    return container.appendingPathComponent("Shared", isDirectory: true)
  }

  /// The files waiting, moved into the app's own temporary folder, as
  /// `{path, name, temporary}`; Dart deletes each once read.
  static func take() -> [[String: Any]] {
    guard let folder else { return [] }
    let manager = FileManager.default
    let temp = manager.temporaryDirectory.appendingPathComponent("shared", isDirectory: true)
    var files: [[String: Any]] = []
    let shares =
      (try? manager.contentsOfDirectory(
        at: folder, includingPropertiesForKeys: [.creationDateKey])) ?? []
    // Oldest first, as they were shared.
    let sorted = shares.sorted { created($0) < created($1) }
    for share in sorted {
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

  private static func created(_ url: URL) -> Date {
    (try? url.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast
  }
}
