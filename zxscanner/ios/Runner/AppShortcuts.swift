import AppIntents

/// The app's App Shortcuts: offered in Spotlight, Siri and the Shortcuts
/// app with no setup, and picked by the Action button. Each phrase names
/// the app, as Siri needs. Their texts in other languages are in
/// <language>.lproj/AppShortcuts.strings.
@available(iOS 16.0, *)
struct ZXScannerShortcuts: AppShortcutsProvider {
  static var appShortcuts: [AppShortcut] {
    AppShortcut(
      intent: ScanIntent(),
      phrases: [
        "Scan a code with \(.applicationName)",
        "Scan with \(.applicationName)",
        "\(.applicationName) scan",
      ],
      shortTitle: "Scan",
      systemImageName: "qrcode.viewfinder")
    AppShortcut(
      intent: ScanPhotosIntent(),
      phrases: [
        "Scan a photo with \(.applicationName)",
        "Read a code in photos with \(.applicationName)",
      ],
      shortTitle: "Scan from photos",
      systemImageName: "photo.on.rectangle")
    AppShortcut(
      intent: ReadClipboardIntent(),
      phrases: [
        "Read the clipboard with \(.applicationName)",
        "Paste into \(.applicationName)",
      ],
      shortTitle: "Read the clipboard",
      systemImageName: "doc.on.clipboard")
    AppShortcut(
      intent: OpenHistoryIntent(),
      phrases: [
        "Open History in \(.applicationName)",
        "Show my scans in \(.applicationName)",
      ],
      shortTitle: "History",
      systemImageName: "clock.arrow.circlepath")
    AppShortcut(
      intent: CreateCodeIntent(),
      phrases: [
        "Create a code with \(.applicationName)",
        "Create a \(\.$kind) code with \(.applicationName)",
        "Make a \(\.$kind) code in \(.applicationName)",
      ],
      shortTitle: "Create a code",
      systemImageName: "qrcode")
    AppShortcut(
      intent: OpenMyCodesIntent(),
      phrases: [
        "Open My codes in \(.applicationName)",
        "Show my code in \(.applicationName)",
      ],
      shortTitle: "My codes",
      systemImageName: "person.crop.square")
  }
}
