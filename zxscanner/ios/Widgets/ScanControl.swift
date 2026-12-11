import AppIntents
import SwiftUI
import WidgetKit

/// Scan in Control Center, on the Lock Screen in place of the torch, and on
/// the Action button: runs [ScanIntent], which opens the app on the camera.
@available(iOS 18.0, *)
struct ScanControl: ControlWidget {
  var body: some ControlWidgetConfiguration {
    StaticControlConfiguration(kind: "com.markosyan.zxscanner.ScanControl") {
      ControlWidgetButton(action: ScanIntent()) {
        Label("Scan", systemImage: "qrcode.viewfinder")
      }
    }
    .displayName("Scan a code")
    .description("Opens ZXScanner on the camera.")
  }
}
