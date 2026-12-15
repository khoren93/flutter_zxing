# Accuracy and speed

## How the scanner works

The camera is [zx_camera](https://pub.dev/packages/zx_camera). Each frame
is read where the camera puts it: in native code on a thread of its own, or
in WebAssembly in a Web Worker on the web. Only the scan window is read,
and only the codes found come to Dart. Frames are read one at a time: a
frame that arrives meanwhile replaces the one waiting, so nothing piles up
and the preview never waits for the reader.

A frame with a code takes about 1 ms on an iPhone 17 Pro Max and 2 ms on a
2020 Pixel 4a; a frame without one, searched in full, up to about 12 ms on
the Pixel. That is well within the 33 ms between frames, so all 30 frames a
second are read.

## Load and battery

Frames stay where the camera puts them: nothing is copied into Dart. On a
Pixel 4a the scanner takes about half the CPU of 4.2, which copied every
frame through the `camera` plugin; on an iPhone, less than half the power
(see [Measured](#measured)). The scanner keeps the rest small:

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

Release builds of the example's scanner screen with a template, the phone
on a stand in front of a scene without a code, then of a QR code: 20
seconds twice each, the worse of the two. CPU is a share of one core, so
100 % is a whole core; the power is the energy of the app's process.
`make perf` in the repository repeats the run.

| | iPhone 17 Pro Max, 4.2 | iPhone 17 Pro Max, 5.0 | Pixel 4a, 4.2 | Pixel 4a, 5.0 |
|---|---|---|---|---|
| Frames read per second | 30 | 30 | 15 | **30** |
| CPU, no code in view | 75 % | **41 %** | 113 % | **51 %** |
| CPU, a code in view | 51 % | **31 %** | 88 % | **49 %** |
| Power, no code in view | 76 mW | **31 mW** | — | — |
| Power, a code in view | 41 mW | **19 mW** | — | — |
| Reading a frame with a code, p95 | 1.1 ms | 1.1 ms | 7.0 ms | **2.0 ms** |

| Images | 3.1.1 | 4.0 |
|---|---|---|
| 32 images, MacBook | 4.8 ms | **0.6 ms** |
| 32 images, Pixel 4a | 15.8 ms | **1.6 ms** |
| 12 MP photo, MacBook | not found; UI frozen 374 ms | **found in 103 ms**, UI not blocked |
| 12 MP photo, Pixel 4a | not found; UI frozen 1.0 s | **found in 219 ms**, UI not blocked |
| 12 MP photo, Chrome (WebAssembly) | not supported | found in 204 ms |

| App size, added to an empty app with a scanner | 4.2 | 5.0 |
|---|---|---|
| Android APK, per ABI (arm64 / armv7 / x86_64) | +2.9 / 2.8 / 3.1 MB | +3.3 / 3.2 / 3.4 MB |
| iOS `.app`, compressed | +1.3 MB | +1.6 MB |
| Web, brotli | 313 KB to read; the 510 KB full module loads when a code is first created | the same, and 308 KB for the camera's frames |

5.0 is a little larger: it brings its own camera, and the `camera` plugin
stays beside it for the deprecated 3.x `ReaderWidget`.

The raw data of the image runs and how to repeat them are in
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
