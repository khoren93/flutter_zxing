# Platforms

The same zxing-cpp code reads on a phone, a desktop and in the browser, so a
code that reads on one platform reads on the others.

| Platform | Read and create | Camera scanner |
|---|---|---|
| Android | ✅ | ✅ |
| iOS | ✅ | ✅ |
| Web | ✅ | ✅ Chrome, Safari, Firefox |
| macOS | ✅ | ✅ with `camera_desktop` |
| Linux | ✅ | ✅ with `camera_desktop` |
| Windows | ✅ | ✅ with `camera_desktop` |

## Off the UI thread

Every call that touches the engine runs on a background isolate, or in a
Web Worker on the web, and returns a `Future`. A 12-megapixel photo is read
without a dropped frame. The scanner decodes only the scan window of each
camera frame.

## The web

The engine is compiled to WebAssembly and runs in a Web Worker. Reading
loads a 312 KB module (brotli); the 507 KB full module loads when the app
first creates a code. See [Installation](./installation#web) for HTTPS and
`--base-href`.

## Camera on the desktop

The `camera` package has no desktop implementations. Add
[`camera_desktop`](https://pub.dev/packages/camera_desktop) to your app and
`BarcodeScanner` works on macOS, Linux and Windows unchanged:

```yaml
dependencies:
  camera_desktop: ^2.0.0
```

- **macOS:** add `NSCameraUsageDescription` to `macos/Runner/Info.plist`,
  and for a sandboxed app `com.apple.security.device.camera` to both
  entitlements files (the example app's `macos/Runner` has them).
- **Linux:** install the GStreamer development packages:
  `libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev gstreamer1.0-plugins-good`.
- **Windows:** nothing more to set up.

Desktop cameras do not report a zoom or a focus, so the zoom stays where it
is set.

## Lenses on iPhones

On iPhones the scanner opens the camera that joins the lenses of the back:
the lens changes as the zoom passes 0.5×, 1× and the telephoto's zoom, and
the camera moves to the ultra-wide lens by itself when a code is too close
for the main one to focus. See
[The controller](../scanning/controller#zoom-torch-and-focus).
