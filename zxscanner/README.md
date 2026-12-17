<div align="center">

# ZXScanner

**Scan and make QR codes and barcodes.**<br>
Free and open source: no ads, no account, no tracking. Works offline.<br>
Built on [flutter_zxing](https://pub.dev/packages/flutter_zxing).

<a href="https://play.google.com/store/apps/details?id=com.markosyan.zxscanner"><img src="https://play.google.com/intl/en_us/badges/static/images/badges/en_badge_web_generic.png" height="72" alt="Get it on Google Play"></a>
<a href="https://khoren.dev/flutter_zxing/zxscanner/"><img src="https://khoren.dev/flutter_zxing/zxscanner-readme/zxscanner-web-button.svg" height="48" alt="Open in the browser"></a>

<sub>Version 2.0 comes to Google Play soon, then to the App Store, Mac, Windows and Linux.</sub>

<img src="https://khoren.dev/flutter_zxing/zxscanner-readme/scan.png" width="150" alt="Scanning a Wi‑Fi code: the network and Open and Copy under the camera">
<img src="https://khoren.dev/flutter_zxing/zxscanner-readme/result.png" width="150" alt="A Wi‑Fi network in History: copy the password, show it as a code, edit a copy">
<img src="https://khoren.dev/flutter_zxing/zxscanner-readme/history.png" width="150" alt="History: links, Wi‑Fi, events, products, contacts and boarding passes, with search and folders">
<img src="https://khoren.dev/flutter_zxing/zxscanner-readme/create.png" width="150" alt="Create: My codes and twelve kinds of codes to make">
<img src="https://khoren.dev/flutter_zxing/zxscanner-readme/my-code.png" width="150" alt="A Wi‑Fi code in its own style, full screen, ready to scan">

</div>

<p align="center">
<img src="https://khoren.dev/flutter_zxing/zxscanner-readme/zxscanner-numbers.svg" width="100%" alt="ZXScanner in numbers: 17 kinds of codes read, more than 20 kinds to create, 7 platforms, 3 languages, no ads or trackers">
</p>

## What it does

- **Scans anything:** QR, Data Matrix, PDF417, Aztec, EAN and UPC, Code 128
  and more, from the camera, photos, PDFs or the clipboard. One code, or many
  in a row.
- **Understands what is inside:** joins Wi‑Fi, adds contacts and events,
  reads payments, 2FA accounts, boarding passes and products, and checks
  links before you open them.
- **Keeps a History** on your device, with search, folders, tags, notes and a
  lock. Export to CSV, Excel or PDF, or sync through your own Google Drive.
- **Makes codes in your style:** colors, shapes, a logo and a frame. Save
  them as PNG, SVG or PDF, print them, or print sheets of labels.
- **Always at hand:** widgets, shortcuts, and on a computer a screen-area
  scan from the menu bar or the tray.

## Private by design

No servers, accounts, ads, analytics or crash reports. History stays on your
device. Online features, such as link checks and product facts, are off until
you turn them on, and each sends only what it looks up. Every detail:
[privacy policy](PRIVACY_POLICY.md).

## Built with

- **[flutter_zxing](https://pub.dev/packages/flutter_zxing)**
  ([repository](https://github.com/khoren93/flutter_zxing)): the scanner, the reading of
  photos and PDFs, what a code holds, and the codes it makes.
- **[zx_camera](https://pub.dev/packages/zx_camera)**
  ([repository](https://github.com/khoren93/flutter_zxing/tree/main/packages/zx_camera)): the
  camera under flutter_zxing's scanner.
- **[zxing-cpp](https://github.com/zxing-cpp/zxing-cpp)**: the engine that
  reads and writes the codes.

ZXScanner is open source under the MIT License. To build it, check it and package it, see
[DEVELOPMENT.md](DEVELOPMENT.md).
