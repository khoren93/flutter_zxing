import UIKit

/// Opens one of the app's links inside the app, for an intent or a
/// Spotlight result: the link goes the way a tapped link goes (Flutter's
/// deep linking hands it to the router). Waits until the app is active,
/// since an intent may run while the app is still coming to the front.
enum EntryOpener {
  /// The links waiting for the app to become active.
  @MainActor private static var waiting: [URL] = []
  @MainActor private static var observer: NSObjectProtocol?

  @MainActor
  static func open(_ link: URL) {
    if UIApplication.shared.applicationState == .active {
      UIApplication.shared.open(link)
      return
    }
    waiting.append(link)
    guard observer == nil else { return }
    observer = NotificationCenter.default.addObserver(
      forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main
    ) { _ in
      MainActor.assumeIsolated { openWaiting() }
    }
  }

  @MainActor
  private static func openWaiting() {
    if let observer { NotificationCenter.default.removeObserver(observer) }
    observer = nil
    // The last one is what the user asked for last.
    if let link = waiting.last { UIApplication.shared.open(link) }
    waiting.removeAll()
  }
}
