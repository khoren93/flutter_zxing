import Cocoa
import UniformTypeIdentifiers

/// "ZXScanner" in the Share menu: copies the pictures and PDFs into the App
/// Group folder ([SharedInbox]) and opens the app on `zxscanner://shared`,
/// which reads them. Without the group (no Apple team yet) it opens the
/// copies with the app instead, as "Open With" does. It shows nothing of
/// its own.
final class ShareViewController: NSViewController {
  override func loadView() {
    view = NSView(frame: .zero)
  }

  override func viewDidAppear() {
    super.viewDidAppear()
    Task { await share() }
  }

  private var started = false

  private func share() async {
    guard !started else { return }
    started = true
    let group = SharedInbox.folder
    // Without the group the copies stay in the extension's own temporary
    // folder, which the system empties.
    let base =
      group ?? FileManager.default.temporaryDirectory.appendingPathComponent(
        "shared", isDirectory: true)
    let share = base.appendingPathComponent(UUID().uuidString, isDirectory: true)
    let items = extensionContext?.inputItems as? [NSExtensionItem] ?? []
    var saved: [URL] = []
    for provider in items.flatMap({ $0.attachments ?? [] }) {
      if let file = await save(provider, into: share) {
        saved.append(file)
      }
    }
    guard !saved.isEmpty else {
      try? FileManager.default.removeItem(at: share)
      extensionContext?.cancelRequest(
        withError: NSError(domain: "com.markosyan.zxscanner.share", code: 1))
      return
    }
    if group != nil {
      NSWorkspace.shared.open(SharedInbox.link)
    } else {
      // …/ZXScanner.app/Contents/PlugIns/ShareExtension.appex
      let app = Bundle.main.bundleURL.deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
      NSWorkspace.shared.open(
        saved, withApplicationAt: app, configuration: NSWorkspace.OpenConfiguration(),
        completionHandler: nil)
    }
    extensionContext?.completeRequest(returningItems: nil)
  }

  /// Writes the picture or PDF of [provider] into [folder].
  private func save(_ provider: NSItemProvider, into folder: URL) async -> URL? {
    guard
      let type = provider.registeredTypeIdentifiers.compactMap(UTType.init).first(where: {
        $0.conforms(to: .pdf) || $0.conforms(to: .image)
      })
    else { return nil }
    var name = provider.suggestedName ?? "Shared"
    if (name as NSString).pathExtension.isEmpty, let ext = type.preferredFilenameExtension {
      name += ".\(ext)"
    }
    // A plain name: never a path out of the folder.
    name = name.replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: ":", with: "_")
    let target = folder.appendingPathComponent(name)
    do {
      try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    } catch {
      return nil
    }
    return await withCheckedContinuation { done in
      // The file is there only while this runs, so it is copied here.
      provider.loadFileRepresentation(forTypeIdentifier: type.identifier) { url, _ in
        if let url, (try? FileManager.default.copyItem(at: url, to: target)) != nil {
          done.resume(returning: target)
          return
        }
        // Some apps give the picture itself rather than a file.
        provider.loadItem(forTypeIdentifier: type.identifier, options: nil) { item, _ in
          let data: Data?
          switch item {
          case let url as URL: data = try? Data(contentsOf: url)
          case let bytes as Data: data = bytes
          case let image as NSImage:
            data = image.tiffRepresentation.flatMap(NSBitmapImageRep.init)?
              .representation(using: .png, properties: [:])
          default: data = nil
          }
          done.resume(returning: (try? data?.write(to: target)) != nil ? target : nil)
        }
      }
    }
  }
}
