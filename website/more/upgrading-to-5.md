# Upgrading to 5.0

5.0 gives the scanner a camera of its own,
[zx_camera](https://pub.dev/packages/zx_camera), on every platform. Each
frame is read where the camera puts it, in native code or in WebAssembly on
the web, and only the codes found come to Dart: on a Pixel 4a the scanner
takes about half the CPU of 4.2, on an iPhone less than half the power.

Most apps change only the version. This page lists what else can need a
change, from the most common.

## Upgrading

1. Raise the constraint in `pubspec.yaml`:

   ```yaml
   dependencies:
     flutter_zxing: ^%VERSION%
   ```

2. Check the minimum versions. The camera needs Android 7 (API 24),
   iOS 15 and macOS 12; Windows and the browsers are in
   [Installation](../guide/installation).

   | Where | What |
   |---|---|
   | `android/app/build.gradle.kts` | `minSdk = 24` |
   | The Runner target in Xcode, iOS | Minimum Deployments: 15.0, and `platform :ios, '15.0'` in `ios/Podfile` if there is one |
   | The Runner target in Xcode, macOS | Minimum Deployments: 12.0, and `platform :osx, '12.0'` in `macos/Podfile` if there is one |

3. On the desktop, remove `camera_desktop` from `pubspec.yaml` if you added
   it for the scanner: zx_camera has its own macOS, Linux and Windows
   cameras. Linux builds need libjpeg instead of GStreamer:
   `sudo apt install libjpeg-dev` on Debian and Ubuntu,
   `sudo dnf install libjpeg-turbo-devel` on Fedora. See
   [Platforms](../guide/platforms#camera-on-the-desktop).

4. If the scanner shows a photo button, pick the photo in the app: see
   [The photo button](#the-photo-button).

5. Build and run.

The permissions are as before: on iOS and macOS `NSCameraUsageDescription`,
and on macOS the camera entitlement; on Android nothing.

## The photo button

flutter_zxing no longer depends on `image_picker`. A template's photo
button shows only when the app picks photos itself, with `onPickImage` on
the template or on `BarcodeScanner`. It gets the scanner's controller, and
`controller.readImage` reports the codes of the photo like the camera's; the
template still shows them, or says the photo has none.

<!-- snippet: skip -->
```dart
// 4.x: the template picked the photo with image_picker.
BarcodeScanner(
  template: const ScannerTemplate.pick(),
  onDetect: (capture) => print(capture.barcode.text),
)

// 5.0: the app adds image_picker (or another picker) and reads the photo.
BarcodeScanner(
  template: const ScannerTemplate.pick(),
  onDetect: (capture) => print(capture.barcode.text),
  onPickImage: (controller) async {
    final photo = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (photo != null) await controller.readImage(await photo.readAsBytes());
  },
)
```

`PickImageButton` in your own overlay takes `onPressed` the same way, in
place of the controller and `onResult`. The 3.x `ReaderWidget` has no
gallery button any more. See
[A photo the user picks](../reading/images#a-photo-the-user-picks).

## Renamed and removed

| 4.x | 5.0 |
|---|---|
| `ScannerController(autoZoom: ...)`, `setAutoZoom`, `toggleAutoZoom` | Gone: the zoom stays where the user or the app sets it. `initialZoom`, `setZoom`, `ZoomButtons` and a pinch zoom. |
| `ScannerState.autoZoom`, `AutoZoomState`, the "Auto" zoom button | Gone, as above |
| `ScannerState.telephotoZoom` | `ScannerState.lensZooms`: the zooms of every lens of the side, such as 0.5, 1 and 4 |
| `onPickImage: () { ... }` | `onPickImage: (controller) { ... }` |
| `PickImageButton(controller, onResult: ...)` | `PickImageButton(onPressed: ...)` |
| `image` 4.0 to 4.12 | `image` 4.13.0 or later: older ones can fill gigabytes of memory from a small crafted file |

Close up, iPhones still move to the ultra-wide lens by themselves: the
scanner opens the camera that joins the lenses of the back. For far, small
and dense codes, see
[Small, dense and far codes](./accuracy-and-speed#small-dense-and-far-codes).

## What reads differently

- **Light-on-dark codes.** `ReaderOptions.camera()`, the scanner's default,
  now reads inverted QR codes, Data Matrix and Aztec too, which makes a
  frame without a code about 15 % slower. `copyWith(tryInvert: false)` turns
  it off in an app that never reads them.
- **Frames.** The camera delivers 30 frames a second where it can, on
  every platform, and the scanner reads every one.

## The 3.x API

The 3.x API (`zx`, `ReaderWidget`, `WriterWidget`…) stays in 5.0, still
deprecated, with the `camera` plugin its `ReaderWidget` uses. It will be
removed in a later major version. See
[Upgrading from 3.x](./upgrading-from-3x).

New in 5.0 besides the camera: focus lock with a long press, the zoom dial,
exposure with a slide after a tap, and the scanner's accessibility. See the
[CHANGELOG](https://github.com/khoren93/flutter_zxing/blob/main/CHANGELOG.md).
