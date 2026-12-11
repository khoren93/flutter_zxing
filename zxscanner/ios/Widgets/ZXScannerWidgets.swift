import SwiftUI
import WidgetKit

/// The app's widgets (board D-08, ZxsOsWidgetsIos): Scan on the Home Screen
/// and the Lock Screen, My code and My codes, and the Scan control of
/// Control Center (iOS 18). Each opens one of the app's links.
@main
struct ZXScannerWidgets: WidgetBundle {
  var body: some Widget {
    ScanWidget()
    MyCodeWidget()
    MyCodesWidget()
    if #available(iOS 18.0, *) {
      ScanControl()
    }
  }
}

/// The board's colours (lib/ui/tokens.dart).
enum Palette {
  /// The lock colour: Scan's button.
  static let mint = Color(red: 0x2E / 255, green: 0xE6 / 255, blue: 0xB5 / 255)
  static let onMint = Color(red: 0x03 / 255, green: 0x26 / 255, blue: 0x1D / 255)
  /// The dark raised surface of Scan.
  static let night = Color(red: 0x16 / 255, green: 0x1A / 255, blue: 0x21 / 255)
  static let nightInk = Color(red: 0xEE / 255, green: 0xF1 / 255, blue: 0xF5 / 255)
  /// Codes sit on white so cameras read them in any theme.
  static let paper = Color.white
  static let ink = Color(red: 0x0E / 255, green: 0x12 / 255, blue: 0x18 / 255)
  static let inkMuted = Color(red: 0x4B / 255, green: 0x55 / 255, blue: 0x63 / 255)
  static let lockInk = Color(red: 0x00 / 255, green: 0x73 / 255, blue: 0x5D / 255)
}

/// The SF Symbol of a kind of content.
func symbol(ofKind kind: String) -> String {
  switch kind {
  case "url": return "link"
  case "wifi": return "wifi"
  case "contact": return "person.crop.circle"
  case "email": return "envelope"
  case "phone": return "phone"
  case "sms": return "message"
  case "geo": return "mappin.and.ellipse"
  case "event": return "calendar"
  case "payment": return "creditcard"
  case "product", "gs1": return "barcode"
  case "otp": return "key"
  case "vin": return "car"
  default: return "qrcode"
  }
}
