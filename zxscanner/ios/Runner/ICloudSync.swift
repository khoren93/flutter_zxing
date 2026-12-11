#if os(iOS)
  import Flutter
#else
  import FlutterMacOS
#endif
import Foundation

/// Sync's files in the app's iCloud container, over `zxscanner/icloud_sync`
/// (lib/platform/sync/icloud_store.dart). Built into the iOS and the macOS
/// app from this one file.
///
/// The container is `ZXSICloudContainer` of Info.plist, empty until the
/// Apple team has it (ios/Flutter/ICloud.xcconfig,
/// macos/Runner/Configs/ICloud.xcconfig): then every call but `container`
/// fails with `notSetUp`. The files are in the container's `Documents`
/// folder; Info.plist has no `NSUbiquitousContainers`, so iCloud Drive does
/// not show them.
///
/// The methods:
/// - `container` → the container's id, or nil when the build has none;
/// - `available` → whether the user is signed in to iCloud with iCloud Drive
///   on for the app;
/// - `list` → `[{name, modified (ms since epoch)}]`, and starts downloading
///   the files not on this device yet;
/// - `read` `{name}` → String;
/// - `write` `{name, text}`;
/// - `remove` `{name}`.
///
/// Errors carry the codes the Dart side knows: `notSetUp`, `signedOut`,
/// `offline`, `full`, `gone` (the file is missing) and `failed`. Everything
/// but `container` runs off the main thread, one call at a time.
final class ICloudSyncChannel: NSObject {
  private let channel: FlutterMethodChannel
  private let queue = DispatchQueue(label: "com.markosyan.zxscanner.icloud", qos: .utility)

  /// How long a listing or a download may take before the place counts
  /// as unreachable.
  private static let timeout: DispatchTimeInterval = .seconds(60)

  /// The container of this build; empty without one.
  static var container: String {
    Bundle.main.object(forInfoDictionaryKey: "ZXSICloudContainer") as? String ?? ""
  }

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "zxscanner/icloud_sync", binaryMessenger: messenger)
    super.init()
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result)
    }
  }

  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    let name = args["name"] as? String ?? ""
    switch call.method {
    case "container":
      result(Self.container.isEmpty ? nil : Self.container)
    case "available":
      run(result) {
        guard !Self.container.isEmpty else { throw SyncError.notSetUp }
        return FileManager.default.ubiquityIdentityToken != nil && self.documents() != nil
      }
    case "list":
      run(result) { try self.list() }
    case "read":
      run(result) { try self.read(self.file(name)) }
    case "write":
      let text = args["text"] as? String ?? ""
      run(result) {
        try self.write(text, to: self.file(name))
        return nil
      }
    case "remove":
      run(result) {
        try self.remove(self.file(name))
        return nil
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  /// Runs [work] on [queue] and answers on the main thread.
  private func run(_ result: @escaping FlutterResult, _ work: @escaping () throws -> Any?) {
    queue.async {
      let answer: Any?
      do {
        answer = try work()
      } catch {
        let problem = SyncError(error)
        answer = FlutterError(
          code: problem.code, message: error.localizedDescription, details: nil)
      }
      DispatchQueue.main.async { result(answer) }
    }
  }

  // MARK: The container

  /// The container's `Documents`, made when missing; nil while signed out
  /// or while iCloud Drive is off for the app. Blocks: never on the main
  /// thread.
  private func documents() -> URL? {
    guard
      let root = FileManager.default.url(
        forUbiquityContainerIdentifier: Self.container)
    else { return nil }
    let documents = root.appendingPathComponent("Documents", isDirectory: true)
    try? FileManager.default.createDirectory(at: documents, withIntermediateDirectories: true)
    return documents
  }

  /// The file [name] in the container; a plain name only.
  private func file(_ name: String) throws -> URL {
    guard !Self.container.isEmpty else { throw SyncError.notSetUp }
    guard FileManager.default.ubiquityIdentityToken != nil else { throw SyncError.signedOut }
    guard !name.isEmpty, !name.contains("/"), !name.hasPrefix(".") else {
      throw SyncError.failed
    }
    guard let documents = documents() else { throw SyncError.signedOut }
    return documents.appendingPathComponent(name, isDirectory: false)
  }

  // MARK: Files

  /// The files of `Documents` as iCloud knows them, also those not on this
  /// device yet, which start downloading.
  private func list() throws -> [[String: Any]] {
    guard !Self.container.isEmpty else { throw SyncError.notSetUp }
    guard FileManager.default.ubiquityIdentityToken != nil else { throw SyncError.signedOut }
    guard documents() != nil else { throw SyncError.signedOut }

    let operations = OperationQueue()
    operations.maxConcurrentOperationCount = 1
    let query = NSMetadataQuery()
    query.operationQueue = operations
    query.searchScopes = [NSMetadataQueryUbiquitousDocumentsScope]
    query.predicate = NSPredicate(format: "%K LIKE '*'", NSMetadataItemFSNameKey)
    let gathered = DispatchSemaphore(value: 0)
    let observer = NotificationCenter.default.addObserver(
      forName: .NSMetadataQueryDidFinishGathering, object: query, queue: operations
    ) { _ in
      query.disableUpdates()
      gathered.signal()
    }
    defer { NotificationCenter.default.removeObserver(observer) }
    operations.addOperation {
      if !query.start() { gathered.signal() }
    }
    let finished = gathered.wait(timeout: .now() + Self.timeout) == .success
    var files: [[String: Any]] = []
    var full = false
    // Read and stopped on the query's own queue, which owns its results.
    operations.addOperation {
      if finished, query.isStarted {
        (files, full) = Self.files(of: query)
      }
      query.stop()
    }
    operations.waitUntilAllOperationsAreFinished()
    guard finished else { throw SyncError.offline }
    if full { throw SyncError.full }
    return files
  }

  /// The files [query] found, and whether iCloud refused one of this
  /// device for the user's quota; those not on this device start
  /// downloading.
  private static func files(of query: NSMetadataQuery) -> ([[String: Any]], Bool) {
    var files: [[String: Any]] = []
    var full = false
    for case let item as NSMetadataItem in query.results {
      guard let url = item.value(forAttribute: NSMetadataItemURLKey) as? URL,
        let name = item.value(forAttribute: NSMetadataItemFSNameKey) as? String,
        !name.hasPrefix(".")
      else { continue }
      if let error = item.value(forAttribute: NSMetadataUbiquitousItemUploadingErrorKey)
        as? NSError, SyncError(error) == .full
      {
        full = true
      }
      let status =
        item.value(forAttribute: NSMetadataUbiquitousItemDownloadingStatusKey) as? String
      if status != NSMetadataUbiquitousItemDownloadingStatusCurrent {
        try? FileManager.default.startDownloadingUbiquitousItem(at: url)
      }
      var file: [String: Any] = ["name": name]
      if let modified = item.value(forAttribute: NSMetadataItemFSContentChangeDateKey)
        as? Date
      {
        file["modified"] = Int64((modified.timeIntervalSince1970 * 1000).rounded())
      }
      files.append(file)
    }
    return (files, full)
  }

  /// The text of [url], downloaded first when it is not on this device.
  private func read(_ url: URL) throws -> String {
    try? FileManager.default.startDownloadingUbiquitousItem(at: url)
    var text: String?
    var failure: Error?
    try coordinate { coordinator, error in
      coordinator.coordinate(readingItemAt: url, options: [], error: error) { url in
        do {
          text = try String(contentsOf: url, encoding: .utf8)
        } catch {
          failure = error
        }
      }
    }
    if let failure { throw failure }
    guard let text else { throw SyncError.failed }
    return text
  }

  /// Writes [text] into [url] as a whole new file.
  private func write(_ text: String, to url: URL) throws {
    var failure: Error?
    try coordinate { coordinator, error in
      coordinator.coordinate(writingItemAt: url, options: .forReplacing, error: error) { url in
        do {
          try Data(text.utf8).write(to: url, options: .atomic)
        } catch {
          failure = error
        }
      }
    }
    if let failure { throw failure }
  }

  /// Deletes [url] on every device; a file already gone is `gone`.
  private func remove(_ url: URL) throws {
    var failure: Error?
    try coordinate { coordinator, error in
      coordinator.coordinate(writingItemAt: url, options: .forDeleting, error: error) { url in
        do {
          try FileManager.default.removeItem(at: url)
        } catch {
          failure = error
        }
      }
    }
    if let failure { throw failure }
  }

  /// Runs a coordinated access; one that waits longer than [timeout], as a
  /// download does offline, is cancelled and counts as `offline`.
  private func coordinate(
    _ access: (NSFileCoordinator, NSErrorPointer) -> Void
  ) throws {
    let coordinator = NSFileCoordinator(filePresenter: nil)
    let done = DispatchSemaphore(value: 0)
    var timedOut = false
    DispatchQueue.global(qos: .utility).async {
      if done.wait(timeout: .now() + Self.timeout) == .timedOut {
        timedOut = true
        coordinator.cancel()
      }
    }
    var error: NSError?
    access(coordinator, &error)
    done.signal()
    if let error {
      throw timedOut ? SyncError.offline : error
    }
  }
}

/// A failure as the Dart side names it.
private enum SyncError: Error, Equatable {
  case notSetUp, signedOut, offline, full, gone, failed

  init(_ error: Error) {
    if let error = error as? SyncError {
      self = error
      return
    }
    let error = error as NSError
    if error.domain == NSPOSIXErrorDomain {
      switch Int32(error.code) {
      case ENOENT: self = .gone
      case ENOSPC, EDQUOT: self = .full
      case ENETDOWN, ENETUNREACH, ETIMEDOUT: self = .offline
      default: self = .failed
      }
      return
    }
    guard error.domain == NSCocoaErrorDomain else {
      if let underlying = error.userInfo[NSUnderlyingErrorKey] as? NSError {
        self = SyncError(underlying)
      } else {
        self = .failed
      }
      return
    }
    switch CocoaError.Code(rawValue: error.code) {
    case .fileNoSuchFile, .fileReadNoSuchFile:
      self = .gone
    case .fileWriteOutOfSpace, .ubiquitousFileNotUploadedDueToQuota:
      self = .full
    case .ubiquitousFileUnavailable, .ubiquitousFileUbiquityServerNotAvailable,
      .userCancelled:
      self = .offline
    default:
      if let underlying = error.userInfo[NSUnderlyingErrorKey] as? NSError {
        self = SyncError(underlying)
      } else {
        self = .failed
      }
    }
  }

  var code: String {
    switch self {
    case .notSetUp: return "notSetUp"
    case .signedOut: return "signedOut"
    case .offline: return "offline"
    case .full: return "full"
    case .gone: return "gone"
    case .failed: return "failed"
    }
  }
}
