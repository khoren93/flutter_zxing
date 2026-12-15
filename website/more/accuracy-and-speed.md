# Accuracy and speed

## How the scanner works

The `camera` plugin delivers frames to Dart. The scanner copies only the
scan window of each frame and decodes it on a background isolate, one frame
at a time: while a frame is decoded, newer frames replace each other, so
nothing piles up. A frame takes 1–9 ms on an iPhone 17 Pro Max and 2–18 ms
on a 2020 Pixel 4a, of the 33–40 ms between frames, so every frame the
camera delivers is decoded, and the frame rate of the camera is the limit.

## Load and battery

Most of the scanner's work is not decoding. The `camera` plugin copies every
frame into Dart, which costs more than reading it: about a quarter of a CPU
core on an iPhone 17 Pro Max and most of a core on a Pixel 4a. The scanner
keeps the rest small:

- A paused scanner, such as under a result sheet, takes no frames and keeps
  only the preview.
- The scan window and the brackets on a code redraw the screen only when
  something moves, not at the display's full rate.
- The blur turns itself off on a phone without room for it (see below).
- The brackets' breathing and the optional scan line draw 30 times a
  second, not at the display's rate, and only while the scanner searches.

`stop()` releases the camera entirely: use it when the scanner is not on
screen for long.

## Small, dense and far codes

A code reads when each module, the narrowest bar or the smallest square,
covers enough camera pixels. From 3 pixels a module it reads at once; from
2 pixels it usually reads; below 2 pixels it rarely does, and no reader
option changes that: only more pixels do. The scanner reads only its scan
window, but at the camera's full detail, so the window's size does not
matter here.

Measured on a Pixel 4a at the default `CameraResolution.hd` (about
1280×720), with codes of 0.5 mm modules on a laptop screen:

| Distance | Zoom | Read |
|---|---|---|
| 20 cm | 1× | 14 of 14 2D codes, including a QR code with 1200 characters and a 10×10 Data Matrix |
| 50 cm | 1× | 1 of 35 codes |
| 50 cm | 2× | 24 of 35 codes |

For a code that is far, small or dense, in this order:

- **Zoom in.** 2× doubles the pixels per module and costs nothing.
  `ZoomButtons` and a pinch let people zoom;
  `ScannerController(initialZoom: 2)` or `ScannerTemplate.small()` starts
  zoomed in. The scanner never zooms by itself, so the preview does not
  jump while people aim.
- **Come closer**, as long as the camera still focuses. iPhones move to the
  ultra-wide lens by themselves for codes too close for the main camera.
- **More resolution.** `CameraResolution.fullHd` gives each module half as
  many pixels again, but decodes more than twice the pixels: on a Pixel 4a
  it doubles the scanner's CPU load and decodes fewer frames a second. Use
  it on recent phones, or for one screen that reads a dense Data Matrix or
  a long GS1 DataBar:

```dart
final controller = ScannerController(
  resolution: CameraResolution.fullHd,
  scanWindow: const ScanWindow.centered(width: 0.9),
);
```

Thin linear codes close up need the same: at 10 cm a Pixel 4a missed seven
linear codes with narrow bars at `hd` and read six of them at `fullHd`.

## Faster frames

- **Fewer formats.** Each format is another search; `formats` with only the
  ones the app needs decodes faster and never mistakes one symbology for
  another.
- **One code per frame.** `maxBarcodes: 1`, the default of
  `ScannerController`, stops at the first code: several times faster on a
  frame with a code. Templates read every code in a frame, to label several
  in view, except `continuous` ones.
- **Light-on-dark codes.** `ReaderOptions.camera()` reads them too, which
  makes a frame without a code about 15 % slower. An app that never reads
  them saves that with `copyWith(tryInvert: false)`.
- **Slow phones.** The dimmed camera around the window is blurred again for
  every frame. Left unset, the scanner turns its blur off by itself when the
  device does not draw its frames in time; `ScannerTheme(scrimBlur: false,
  blur: false)` turns it off from the start, `true` keeps it on.

## Photos and files

Image files are read at full resolution, with every search strategy of
`ReaderOptions()` on, including a smaller copy of large images
(`tryDownscale`). A 12-megapixel photo with a small, dense QR code is found
in about 100 ms on a MacBook and 220 ms on a 2020 Pixel 4a, without
blocking the UI.

## Measured

Release builds. The phone was held on a QR code until 1000 frames with the
code were decoded. Scan window 60% × 80% of the frame, 1280×720 frames.
*Scan latency* is from the frame arriving in Dart to its barcodes being
back on the UI isolate.

| Device | Decoded per second | Frames skipped | Scan latency avg / p95 | UI frames over 16 ms |
|---|---|---|---|---|
| iPhone 17 Pro Max | 30 | 0 | 2.6 / 3.6 ms | 0 of 1073 |
| Pixel 4a (2020) | 24.9 | 0 | 3.0 / 9.5 ms | 0 of 1246 |
| Safari, MacBook camera | 30 | — | 9.6 / 12 ms | 0 of 1140 |
| Safari, iPhone 17 Pro Max | 30 | — | 9.0 / 12 ms | 0 of 1129 |

| Images | 3.1.1 | 4.0 |
|---|---|---|
| 32 images, MacBook | 4.8 ms | **0.6 ms** |
| 32 images, Pixel 4a | 15.8 ms | **1.6 ms** |
| 12 MP photo, MacBook | not found; UI frozen 374 ms | **found in 103 ms**, UI not blocked |
| 12 MP photo, Pixel 4a | not found; UI frozen 1.0 s | **found in 219 ms**, UI not blocked |
| 12 MP photo, Chrome (WebAssembly) | not supported | found in 204 ms |

| App size, added to an empty app | 3.1.1 | 4.0 |
|---|---|---|
| Android APK, per ABI (arm64 / armv7 / x86_64) | +6.1 / 6.0 / 6.3 MB | **+2.7 / 2.6 / 2.9 MB** |
| iOS `.app`, compressed | +2.2 MB | **+1.0 MB** |
| Web, brotli | — | 312 KB to read; the 507 KB full module loads when a code is first created |

The raw data and how to repeat a run are in
[benchmark/BENCHMARKS.md](https://github.com/khoren93/flutter_zxing/blob/main/benchmark/BENCHMARKS.md).

## Limits

What zxing-cpp, the engine, does not read or reads wrong, and what to do
about it.

- **Light-on-dark linear codes and PDF417.** Inverted codes are read only
  for QR codes (with Micro QR and rMQR), Data Matrix and Aztec. Print other
  formats dark on light.
- **Tilted codes.** PDF417, Compact PDF417, MicroPDF417, the stacked
  DataBar formats, DataBar Limited and MaxiCode need the phone held about
  parallel to the code. QR codes, Data Matrix, EAN, UPC and Code 128
  forgive much more.
- **MaxiCode** is read from clean images only (a code without background,
  not skewed), not from the camera.
- **DataBar Stacked Omnidirectional** can be missed among other codes in
  one image. Alone in the view, it reads.
- **DataBar Expanded Stacked** sometimes comes back as DataBar Expanded,
  with its outline mirrored.
- **Damaged Compact PDF417** codes can stop the read of the whole image:
  nothing else in it is found either. The app does not crash.
- **Wrong reads from patterns.** With every format on, the default, ITF can
  read a short wrong number from stripes or another barcode, and
  DX Film Edge can read a code backwards. List only the formats the app
  needs in `formats`.
- **Scaled images.** A code resized by a fraction, such as 2.5 pixels a
  module, can be missed where 2 or 3 pixels read. Resize codes by whole
  numbers before reading them from a file.
- **Damaged, blurred and curved codes.** zxing-cpp is a classic decoder.
  Machine-learning decoders such as ML Kit tend to read codes it misses:
  see [Coming from mobile_scanner](./from-mobile-scanner#compared).
