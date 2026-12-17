<div align="center">

# flutter_zxing

**Scan and create QR codes and barcodes in Flutter.**<br>
32 formats, six platforms, a ready-made scanner in your brand's colors.<br>
Everything on the device: no ML Kit, no Google Play services, no network.

[![pub version](https://img.shields.io/pub/v/flutter_zxing.svg?label=pub&color=0175C2)](https://pub.dev/packages/flutter_zxing)
[![pub likes](https://img.shields.io/pub/likes/flutter_zxing?color=0175C2)](https://pub.dev/packages/flutter_zxing/score)
[![pub points](https://img.shields.io/pub/points/flutter_zxing?color=0175C2)](https://pub.dev/packages/flutter_zxing/score)
[![CI](https://github.com/khoren93/flutter_zxing/actions/workflows/main.yml/badge.svg?branch=main)](https://github.com/khoren93/flutter_zxing/actions/workflows/main.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](https://github.com/khoren93/flutter_zxing/blob/main/LICENSE)

<a href="https://khoren.dev/flutter_zxing/demo/"><img src="https://khoren.dev/flutter_zxing/charts/demo-button.svg" height="48" alt="Try the live demo"></a>
&nbsp;
<a href="https://khoren.dev/flutter_zxing/"><img src="https://khoren.dev/flutter_zxing/charts/docs-button.svg" height="48" alt="Read the documentation"></a>

<sub>The demo runs in your browser with your camera. [16 templates](https://khoren.dev/flutter_zxing/templates) · [API reference](https://pub.dev/documentation/flutter_zxing/latest/)</sub>

<img src="https://khoren.dev/flutter_zxing/shots/laser.png" width="148" alt="Scanning with a scan line">
<img src="https://khoren.dev/flutter_zxing/shots/pick.png" width="148" alt="Several codes labelled in view">
<img src="https://khoren.dev/flutter_zxing/shots/check-in-ok.png" width="148" alt="Check-in template with an accepted ticket">
<img src="https://khoren.dev/flutter_zxing/shots/ticket.png" width="148" alt="Boarding pass read and shown">
<img src="https://khoren.dev/flutter_zxing/shots/minimal-searching.png" width="148" alt="Searching, with zoom buttons">
<br>
<img src="https://khoren.dev/flutter_zxing/shots/payment.png" width="148" alt="Paying with a QR code">
<img src="https://khoren.dev/flutter_zxing/shots/content.png" width="148" alt="A Wi‑Fi code, ready to connect">
<img src="https://khoren.dev/flutter_zxing/shots/theme-brand.png" width="148" alt="The scanner in a brand color">
<img src="https://khoren.dev/flutter_zxing/shots/create.png" width="148" alt="A styled Wi‑Fi QR code made in the app">
<img src="https://khoren.dev/flutter_zxing/shots/label-sheet.png" width="148" alt="A sheet of numbered labels to print">

</div>

## Features

- **A whole scanner in one line:** 16 templates (payments, tickets, check-in,
  retail, logistics…) with a result sheet, or the camera with your own UI.
- **Your brand's look:** colors, scan window, buttons, icons and texts, in
  nine languages.
- **32 formats to read, 30 to create**, the same on every platform.
- **Knows what is inside:** links, Wi‑Fi, contacts, payments, tickets, GS1
  and more, as Dart types.
- **Codes as widgets:** colors, rounded or dot modules, a logo; PNG, SVG, PDF
  and label sheets.
- **Fast and private:** every camera frame is read, on the device, off the UI
  thread.

<p align="center">
  <img src="https://khoren.dev/flutter_zxing/codes/style-soft.png" width="110" alt="Soft style">
  <img src="https://khoren.dev/flutter_zxing/codes/style-dots.png" width="110" alt="Dots style">
  <img src="https://khoren.dev/flutter_zxing/codes/style-lagoon.png" width="110" alt="Lagoon style">
  <img src="https://khoren.dev/flutter_zxing/codes/style-night.png" width="110" alt="Night style">
  <img src="https://khoren.dev/flutter_zxing/codes/logo.png" width="110" alt="QR code with a logo">
  <img src="https://khoren.dev/flutter_zxing/codes/caption-card.png" width="96" alt="QR code on a card with a caption">
</p>

## Performance

<p align="center">
<img src="https://khoren.dev/flutter_zxing/charts/scanner.svg" width="100%" alt="The scanner of 5.0 against 4.2: every frame read on a Pixel 4a, 2.2 times less CPU, 2.5 times less power on an iPhone 17 Pro Max, a frame with a code read 3.5 times faster">
</p>

<p align="center">
<img src="https://khoren.dev/flutter_zxing/charts/images.svg" width="100%" alt="Images with 4.0 against 3.1.1: 8 to 10 times faster, and a 12 megapixel photo found without freezing the UI where 3.1.1 froze it and found nothing">
</p>

Small too: +3.3 MB per Android ABI, +1.6 MB on iOS, 313 KB on the web.
All numbers, how they were measured and what the engine does not read:
[Accuracy and speed](https://khoren.dev/flutter_zxing/more/accuracy-and-speed).

## Why flutter_zxing

<p align="center">
<img src="https://khoren.dev/flutter_zxing/charts/compared.svg" width="100%" alt="flutter_zxing against mobile_scanner 7: 32 formats read against 13 with ML Kit on Android, 6 platforms against 4, 30 formats created against none, 16 scanner templates against none">
</p>

Choose it when privacy, offline use or Google-free builds matter, when you
need Linux, Windows or rarer formats, or scanning and creating in one package.
Machine-learning scanners such as mobile_scanner read damaged and far-away
codes better: [the honest comparison](https://khoren.dev/flutter_zxing/more/from-mobile-scanner)
covers both sides and maps its API to ours.

## Quick start

```bash
flutter pub add flutter_zxing:^5.0.0-beta.2
```

```dart
import 'package:flutter_zxing/scanner.dart';

// Scan one code and come back with it (null if the user closes the scanner).
final Barcode? barcode = await scanBarcode(context);

// A scanner screen in your own page: camera, buttons, hints and a result sheet.
BarcodeScanner(
  template: const ScannerTemplate.minimal(),
  onDetect: (capture) => print(capture.barcode.text),
)

// A QR code.
const BarcodeView('https://pub.dev/packages/flutter_zxing', width: 200)
```

No CMake, CocoaPods or Gradle setup: a build hook compiles the engine.
Needs Flutter 3.41 or newer and the camera permission on
[iOS and Android](https://khoren.dev/flutter_zxing/guide/installation).

## Documentation

| | |
|---|---|
| **Scanning** | [Scan one code](https://khoren.dev/flutter_zxing/scanning/scan-one-code) · [Templates](https://khoren.dev/flutter_zxing/scanning/templates) · [Colours and texts](https://khoren.dev/flutter_zxing/scanning/theming) · [Your own UI](https://khoren.dev/flutter_zxing/scanning/custom-ui) · [The controller](https://khoren.dev/flutter_zxing/scanning/controller) |
| **Images** | [Read an image](https://khoren.dev/flutter_zxing/reading/images) · [Reader options](https://khoren.dev/flutter_zxing/reading/options) |
| **Creating** | [Barcodes as widgets](https://khoren.dev/flutter_zxing/creating/barcode-view) · [Styles and logos](https://khoren.dev/flutter_zxing/creating/styles) · [PNG, SVG and PDF](https://khoren.dev/flutter_zxing/creating/export) · [Label sheets](https://khoren.dev/flutter_zxing/creating/label-sheets) · [Many codes](https://khoren.dev/flutter_zxing/creating/batches) |
| **Content** | [What is in a code](https://khoren.dev/flutter_zxing/content/overview) · [Payments](https://khoren.dev/flutter_zxing/content/payments) · [Building content](https://khoren.dev/flutter_zxing/content/building) |
| **Recipes** | [Use cases](https://khoren.dev/flutter_zxing/use-cases): 26 screens to copy, from tickets at the door to a Wi‑Fi card for guests |
| **Reference** | [Formats](https://khoren.dev/flutter_zxing/formats) · [Accuracy and speed](https://khoren.dev/flutter_zxing/more/accuracy-and-speed) · [Upgrading to 5.0](https://khoren.dev/flutter_zxing/more/upgrading-to-5) · [API reference](https://pub.dev/documentation/flutter_zxing/latest/) |

## Platforms

| Android | iOS | Web | macOS | Linux | Windows |
|:---:|:---:|:---:|:---:|:---:|:---:|
| 7+ | 15+ | Chrome, Edge, Safari 16.4+, Firefox 132+ | 12+ | V4L2, libjpeg | 10+ |

Scanning, reading images and creating codes work on all six.

## Built on and with

- **[zx_camera](https://pub.dev/packages/zx_camera)**
  ([repository](https://github.com/khoren93/flutter_zxing/tree/main/packages/zx_camera)) is the
  scanner's camera, from the same authors: frames stay in native code, or in
  WebAssembly on the web, and only the codes found come to Dart. Use it on its
  own for OpenCV, machine learning or any work on camera frames.
- **[zxing-cpp](https://github.com/zxing-cpp/zxing-cpp)** is the engine that
  reads and writes the codes.
- **[ZXScanner](https://github.com/khoren93/flutter_zxing/tree/main/zxscanner)** is a free scanner app built
  with flutter_zxing:
  [Google Play](https://play.google.com/store/apps/details?id=com.markosyan.zxscanner)
  · [in the browser](https://khoren.dev/flutter_zxing/zxscanner/).

## Upgrading

- **From 4.x** most apps change only the version:
  [Upgrading to 5.0](https://khoren.dev/flutter_zxing/more/upgrading-to-5).
- **From 3.x** the old API keeps working, deprecated, and each old name
  points to its replacement:
  [Upgrading from 3.x](https://khoren.dev/flutter_zxing/more/upgrading-from-3x).

What changed in each version: the
[CHANGELOG](https://github.com/khoren93/flutter_zxing/blob/main/CHANGELOG.md).

## Contributing

Bug reports, ideas and pull requests are welcome. See
[CONTRIBUTING.md](https://github.com/khoren93/flutter_zxing/blob/main/CONTRIBUTING.md)
to build the package and run the demo and the tests.

## License

MIT, see [LICENSE](https://github.com/khoren93/flutter_zxing/blob/main/LICENSE).
zxing-cpp is licensed under Apache 2.0.
