# Platforms

The same zxing-cpp code reads on a phone, a desktop and in the browser, so a
code that reads on one platform reads on the others.

| Platform | Read and create | Camera scanner | Needs |
|---|---|---|---|
| Android | ✅ | ✅ | Android 7 (API 24) |
| iOS | ✅ | ✅ | iOS 15 |
| Web | ✅ | ✅ | Chrome, Edge, Safari 16.4, Firefox 132 |
| macOS | ✅ | ✅ | macOS 12 |
| Linux | ✅ | ✅ | a camera of V4L2, libjpeg |
| Windows | ✅ | ✅ | Windows 10 |

The camera is [zx_camera](https://pub.dev/packages/zx_camera), on every
platform.

## Off the UI thread

Every call that touches the engine runs on a background isolate, or in a
Web Worker on the web, and returns a `Future`. A 12-megapixel photo is read
without a dropped frame. The scanner reads each camera frame where the
camera puts it, in native code, and only the scan window of it; only the
codes found come to Dart.

## The web

The engine is compiled to WebAssembly and runs in a Web Worker. Reading
loads a 313 KB module (brotli); the 510 KB full module loads when the app
first creates a code. The scanner reads the camera's frames in a module of
its own, also WebAssembly, of 308 KB. See [Installation](./installation#web) for HTTPS
and `--base-href`.

## Camera on the desktop

`BarcodeScanner` works on macOS, Linux and Windows as on a phone:

- **macOS:** add `NSCameraUsageDescription` to `macos/Runner/Info.plist`,
  and `com.apple.security.device.camera` to both
  `macos/Runner/*.entitlements` (the example app's `macos/Runner` has
  them). With `NSCameraUseContinuityCameraDeviceType` in `Info.plist`, an
  iPhone nearby is a camera too.
- **Linux:** libjpeg to build the app, for cameras that send JPEG:
  `sudo apt install libjpeg-dev` on Debian and Ubuntu,
  `sudo dnf install libjpeg-turbo-devel` on Fedora. The user needs to be
  allowed to open the camera in `/dev`, as the desktop of most
  distributions allows; otherwise to be in its group, often `video`. With
  the headers of PipeWire too (`libpipewire-0.3-dev`, `pipewire-devel`),
  the cameras that only libcamera drives work too.
- **Windows:** nothing more to set up. Where the privacy settings keep the
  camera from desktop apps, the scanner says camera access is off.

Most desktop cameras cannot zoom or focus on a point: the scanner hides
those controls there. Focus on a point works on macOS where the camera can.

## Lenses on iPhones

On iPhones the scanner opens the camera that joins the lenses of the back:
the lens changes as the zoom passes 0.5×, 1× and the telephoto's zoom, and
the camera moves to the ultra-wide lens by itself when a code is too close
for the main one to focus. See
[The controller](../scanning/controller#zoom-torch-and-focus).
