import UIKit
import UniformTypeIdentifiers

/// "ZXScanner" in the share sheet: copies the pictures and PDFs into the App
/// Group folder ([SharedInbox]) and opens the app on `zxscanner://shared`,
/// which reads them. It shows nothing of its own.
final class ShareViewController: UIViewController {
  private var started = false

  override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated)
    guard !started else { return }
    started = true
    Task { await share() }
  }

  private func share() async {
    guard let inbox = SharedInbox.folder else {
      return fail()
    }
    let share = inbox.appendingPathComponent(UUID().uuidString, isDirectory: true)
    let items = extensionContext?.inputItems as? [NSExtensionItem] ?? []
    var saved = 0
    for provider in items.flatMap({ $0.attachments ?? [] }) {
      if await save(provider, into: share) {
        saved += 1
      }
    }
    guard saved > 0 else {
      try? FileManager.default.removeItem(at: share)
      return fail()
    }
    openApp()
    extensionContext?.completeRequest(returningItems: nil)
  }

  private func fail() {
    extensionContext?.cancelRequest(
      withError: NSError(domain: "com.markosyan.zxscanner.share", code: 1))
  }

  /// Writes the picture or PDF of [provider] into [folder].
  private func save(_ provider: NSItemProvider, into folder: URL) async -> Bool {
    guard
      let type = provider.registeredTypeIdentifiers.compactMap(UTType.init).first(where: {
        $0.conforms(to: .pdf) || $0.conforms(to: .image)
      })
    else { return false }
    var name = provider.suggestedName ?? "Shared"
    if (name as NSString).pathExtension.isEmpty, let ext = type.preferredFilenameExtension {
      name += ".\(ext)"
    }
    // A plain name: never a path out of the folder.
    name = name.replacingOccurrences(of: "/", with: "_")
    let target = folder.appendingPathComponent(name)
    do {
      try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    } catch {
      return false
    }
    return await withCheckedContinuation { done in
      // The file is there only while this runs, so it is copied here.
      provider.loadFileRepresentation(forTypeIdentifier: type.identifier) { url, _ in
        if let url, (try? FileManager.default.copyItem(at: url, to: target)) != nil {
          done.resume(returning: true)
          return
        }
        // Some apps give the picture itself rather than a file.
        provider.loadItem(forTypeIdentifier: type.identifier, options: nil) { item, _ in
          let data: Data?
          switch item {
          case let url as URL: data = try? Data(contentsOf: url)
          case let bytes as Data: data = bytes
          case let image as UIImage: data = image.pngData()
          default: data = nil
          }
          done.resume(returning: (try? data?.write(to: target)) != nil)
        }
      }
    }
  }

  /// Extensions cannot open URLs themselves; the app object up the responder
  /// chain can.
  private func openApp() {
    var responder: UIResponder? = self
    while let next = responder {
      if let application = next as? UIApplication {
        application.open(SharedInbox.link, options: [:], completionHandler: nil)
        return
      }
      responder = next.next
    }
  }
}
