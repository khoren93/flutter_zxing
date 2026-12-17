# zx_camera

[![pub package](https://img.shields.io/pub/v/zx_camera.svg)](https://pub.dev/packages/zx_camera)
[![CI](https://github.com/khoren93/flutter_zxing/actions/workflows/zx_camera.yml/badge.svg)](https://github.com/khoren93/flutter_zxing/actions/workflows/zx_camera.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

**The Flutter camera for apps that work on its frames:** OpenCV, machine
learning, computer vision, code reading. Your code reads each frame where the
camera wrote it, without a copy and away from the UI. The preview stays
smooth, and the phone stays cool.

<p align="center">
<a href="https://khoren.dev/flutter_zxing/zx_camera/guide/quick-start"><img src="https://khoren.dev/flutter_zxing/zx_camera/charts/docs-button.svg" height="48" alt="Read the documentation"></a>
</p>

<p align="center">
<img src="https://khoren.dev/flutter_zxing/zx_camera/charts/at-a-glance.svg" width="100%" alt="zx_camera against camera: 4.6 times less CPU and 19 times less memory delivering frames on a Pixel 4a, 17 times less energy for a document outline on an iPhone 17 Pro Max, 1.5 times more frames for faces on a Pixel 4a">
</p>

<p align="center">
<img src="https://khoren.dev/flutter_zxing/zx_camera/shots/camera-zx.png" width="150" alt="The example app: edges found on every frame with zx_camera, and what it costs">
<img src="https://khoren.dev/flutter_zxing/zx_camera/shots/camera-plugin.png" width="150" alt="The same work on the camera plugin, and what it costs">
<img src="https://khoren.dev/flutter_zxing/zx_camera/shots/diagnostics.png" width="150" alt="Diagnostics: the same tests on both plugins, one after the other">
<img src="https://khoren.dev/flutter_zxing/zx_camera/shots/results.png" width="150" alt="The results: zx_camera against the camera plugin">
<img src="https://khoren.dev/flutter_zxing/zx_camera/shots/time.png" width="150" alt="Where the time of a frame goes on each plugin">
</p>

<p align="center"><sub>The example app measures both plugins on your own phone.</sub></p>

## Why it is faster

The `camera` plugin copies every frame into the UI isolate. On a Pixel 4a at
1080p that alone takes 228 % of a processor core, before your code does
anything.

`zx_camera` does not move frames. Your code comes to the frame instead:

- **Native code** (C, C++, Rust) runs on a thread of its own. No Dart runs per
  frame.
- **Dart** runs in a background isolate. OpenCV reads the camera's own buffer.
- **`images()`** gives plain copies, already converted and scaled in native
  code, when simple is enough.

A slow processor skips frames. It never slows down the camera or the preview.

<p align="center">
<img src="https://khoren.dev/flutter_zxing/zx_camera/charts/every-frame.svg" width="100%" alt="CPU on a Pixel 4a and energy on an iPhone 17 Pro Max for seven kinds of work on every frame: zx_camera costs less on each">
</p>

<p align="center">
<a href="https://khoren.dev/flutter_zxing/zx_camera/more/measurements"><img src="https://khoren.dev/flutter_zxing/zx_camera/charts/measurements-button.svg" height="40" alt="See all the measurements"></a>
</p>

## Quick start

```sh
flutter pub add zx_camera
```

```dart
final camera = ZxCamera();
await camera.open();

// In the widget tree:
ZxCameraPreview(camera);

// On every frame, in a background isolate, without a copy:
final task = camera.process(meanBrightness);
task.results.listen(print);
```

On Android, Windows and the web there is nothing more to set up. iOS and macOS
need a camera usage line in `Info.plist`, and Linux needs libjpeg:
[Setting up](https://khoren.dev/flutter_zxing/zx_camera/guide/setting-up).

## What you get

- **Frames without copies** for native code, Dart isolates and OpenCV; on Apple
  platforms also the `CVPixelBuffer` for Vision, Core ML and Metal.
- **Several processors at once**, each at its own pace, with statistics.
- **A camera that looks after itself:** it stops in the background and comes
  back after a call, another app, a cable plugged in again or a permission
  given in the settings.
- **An upright preview** on any device orientation, with an overlay that maps
  every frame pixel to the screen.
- **All the lenses of an iPhone as one camera**, from 0.5× to the telephoto, as
  in its Camera app.
- **Six platforms**, the same C code on each, and WebAssembly in a worker on
  the web.
- **Fake cameras for tests** that run the real core, with no device.

| Android | iOS | macOS | Windows | Linux | Web |
|---|---|---|---|---|---|
| 7+ | 15+ | 12+ | 10+ | V4L2 cameras | Chrome, Edge, Safari 16.4+, Firefox 132+ |

Photos come in 0.2, video recording later.
[What each platform can do](https://khoren.dev/flutter_zxing/zx_camera/guide/platforms).

## Used by

- **[flutter_zxing](https://pub.dev/packages/flutter_zxing)**
  ([repository](https://github.com/khoren93/flutter_zxing)): QR code and barcode scanning
  for Flutter. Its scanner runs on zx_camera and reads every frame in native
  code.

## Documentation

| | |
|---|---|
| [Quick start](https://khoren.dev/flutter_zxing/zx_camera/guide/quick-start) | A preview and the first processor |
| [The camera](https://khoren.dev/flutter_zxing/zx_camera/camera/preview) | Preview, state, controls, lenses |
| [Frames](https://khoren.dev/flutter_zxing/zx_camera/frames/dart) | Dart, OpenCV, native code, WebAssembly, copies, results on screen |
| [Coming from `camera`](https://khoren.dev/flutter_zxing/zx_camera/more/from-camera) | Every `camera` call and what replaces it |
| [Testing](https://khoren.dev/flutter_zxing/zx_camera/more/testing) | Fake cameras through the real core |
| [Measurements](https://khoren.dev/flutter_zxing/zx_camera/more/measurements) | Every test on both phones, and how it was measured |

The [example app](example) shows all of it and runs the comparison with
`camera` on your own device.
