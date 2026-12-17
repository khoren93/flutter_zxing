## 0.1.3

* A shorter README, with the measurements against the `camera` plugin as
  charts; every detail is on [the site](https://khoren.dev/flutter_zxing/zx_camera/).

## 0.1.2

* On the web, a camera chosen by its id opens also when it cannot give the
  frame rate asked for, as a camera chosen by its side did.
* On the web, a camera that gives no frames fails after 15 seconds, as on the
  other platforms, where closing it waited until frames came.
* On Windows, a camera that gives its frames bottom up delivers them, where
  it showed nothing; and a picture of an odd width or height no longer costs
  more with each frame.
* On Linux, the preview alone no longer shows parts of the next frame of a
  camera, and a camera with few buffers no longer stands still while
  processors hold its frames.

## 0.1.1

* On the web on iPhones and iPads, the frames of processors stand as the
  preview does, where they came turned on their side.
* A resolution given upright, such as `ZxCameraResolution(1080, 1920)`, is
  the same in landscape: it gave frames of another shape before.
* The preview on iOS shows saturated colors as they are at HD and more, where
  they looked dull; `ZxCameraConfig.matchPreviewColors: false` saves the copy
  that costs.
* `focusAt(point, lock: true)` holds focus and exposure on a place until
  `resetFocus`, whatever the scene does; `ZxCameraState.focusLocked` and
  `ZxCameraDevice.canLockFocus` tell.
* Without a C compiler, the build says what to install instead of failing
  with "System not configured correctly".
* A hot restart no longer prints "The isolate of the processor has ended"
  for a processor in Dart.

## 0.1.0

The first release, for Android, iOS, macOS, Windows, Linux and the web.

* **A camera that follows the app:** `ZxCamera` stops in the background and
  comes back on its own, also after a call or another app took the camera,
  when an unplugged camera is plugged in again, and when the user allows the
  camera in the settings. What it does is a `ValueListenable`.
* **Frames without copies:** processors in native code on a thread of their
  own, processors in Dart in background isolates, and a stream of converted
  copies, each at its own pace.
* **A preview** that is upright however the device is held, with an overlay
  that knows where the pixels of a frame are on the screen.
* **Controls:** the camera, the size and the rate of the frames, zoom with the
  points where lenses switch, torch, focus on a point, exposure.
* **The web:** the browser's camera, processors in Dart on the page, and the
  same C processors built for WebAssembly, in a worker.
* **Cameras for tests** in `package:zx_camera/testing.dart`.
