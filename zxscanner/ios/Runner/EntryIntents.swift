import AppIntents

// The app's actions for Shortcuts, Siri, Spotlight and the Action button
// (AppShortcuts.swift); Scan is in ScanIntent.swift. Each opens the app on
// one of its links (EntryLink), so the app routes them like any other.

@available(iOS 16.0, *)
struct ScanPhotosIntent: AppIntent {
  static let title: LocalizedStringResource = "Scan from photos"
  static let description = IntentDescription("Opens ZXScanner and picks photos to read codes in.")
  static let openAppWhenRun = true

  @MainActor
  func perform() async throws -> some IntentResult {
    EntryOpener.open(EntryLink.photos)
    return .result()
  }
}

@available(iOS 16.0, *)
struct ReadClipboardIntent: AppIntent {
  static let title: LocalizedStringResource = "Read the clipboard"
  static let description = IntentDescription(
    "Opens ZXScanner and reads the code in the copied picture or text.")
  static let openAppWhenRun = true

  @MainActor
  func perform() async throws -> some IntentResult {
    EntryOpener.open(EntryLink.paste)
    return .result()
  }
}

@available(iOS 16.0, *)
struct OpenHistoryIntent: AppIntent {
  static let title: LocalizedStringResource = "Open History"
  static let description = IntentDescription(
    "Opens the codes you scanned and made, searching for words if you give them.")
  static let openAppWhenRun = true

  @Parameter(title: "Search for")
  var search: String?

  static var parameterSummary: some ParameterSummary {
    Summary("Open History searching for \(\.$search)")
  }

  @MainActor
  func perform() async throws -> some IntentResult {
    EntryOpener.open(EntryLink.history(search: search))
    return .result()
  }
}

@available(iOS 16.0, *)
struct CreateCodeIntent: AppIntent {
  static let title: LocalizedStringResource = "Create a code"
  static let description = IntentDescription(
    "Opens the form of a kind of code, or every kind when none is given.")
  static let openAppWhenRun = true

  @Parameter(title: "Kind")
  var kind: CodeKind?

  static var parameterSummary: some ParameterSummary {
    Summary("Create a \(\.$kind) code")
  }

  init() {}

  init(kind: CodeKind) {
    self.kind = kind
  }

  @MainActor
  func perform() async throws -> some IntentResult {
    EntryOpener.open(kind.map { EntryLink.create(kind: $0.rawValue) } ?? EntryLink.kinds)
    return .result()
  }
}

@available(iOS 16.0, *)
struct OpenMyCodesIntent: AppIntent {
  static let title: LocalizedStringResource = "Open My codes"
  static let description = IntentDescription(
    "Opens your own codes, such as your Wi‑Fi or your card, to show them.")
  static let openAppWhenRun = true

  @MainActor
  func perform() async throws -> some IntentResult {
    EntryOpener.open(EntryLink.mine)
    return .result()
  }
}

/// The kinds of code Create offers through Shortcuts and Siri: the
/// everyday ones and products. The raw values are the app's names of the
/// kinds (lib/features/create/create_kinds.dart).
@available(iOS 16.0, *)
enum CodeKind: String, AppEnum {
  case link
  case text
  case wifi
  case contact
  case email
  case phone
  case sms
  case geo
  case event
  case product

  static let typeDisplayRepresentation: TypeDisplayRepresentation = "Kind of code"

  static let caseDisplayRepresentations: [CodeKind: DisplayRepresentation] = [
    .link: "Link",
    .text: "Text",
    .wifi: "Wi‑Fi",
    .contact: "Contact",
    .email: "Email",
    .phone: "Phone call",
    .sms: "Message",
    .geo: "Location",
    .event: "Event",
    .product: "Product",
  ]
}
