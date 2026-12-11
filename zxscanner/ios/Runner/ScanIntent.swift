import AppIntents

/// Scan a code: opens the app on the camera. Built into the app and the
/// widget extension, as the Scan control runs it; with openAppWhenRun the
/// system runs it in the app.
@available(iOS 16.0, *)
struct ScanIntent: AppIntent {
  static let title: LocalizedStringResource = "Scan a code"
  static let description = IntentDescription("Opens ZXScanner on the camera.")
  static let openAppWhenRun = true

  @MainActor
  func perform() async throws -> some IntentResult {
    EntryOpener.open(EntryLink.scan)
    return .result()
  }
}
