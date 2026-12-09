# Platforms

| | Android | iOS | macOS | Windows | Linux | Web |
|---|---|---|---|---|---|---|
| Needs | Android 7 (API 24) | iOS 15 | macOS 12 | Windows 10 | a camera of V4L2, libjpeg | Chrome, Edge, Safari 16.4, Firefox 132 |
| Preview, frames, camera choice, resolution, frame rate | yes | yes | yes | yes | yes | yes |
| Zoom, torch, exposure | yes | yes | no | no | no | where the browser can |
| Focus on a point | yes | yes | where the camera can | no | no | Chrome |
| Lock of focus and exposure | yes | yes | where the camera can | no | no | Chrome: focus, exposure where the camera can |
| Lenses as one camera, with the zooms where they switch | where the device tells | yes | — | — | — | — |
| Native processors | yes | yes | yes | yes | yes | in WebAssembly |
| Dart processors | in background isolates | in background isolates | in background isolates | in background isolates | in background isolates | on the page's main thread |

`state.device` tells what the open camera can do, so an app shows only the
controls that work: `hasTorch`, `canFocus`, `canLockFocus`, `minZoom` and `maxZoom`, the limits
of the exposure.

Photos come in 0.2, video recording later. There is no audio.

## What each uses

- **Android:** CameraX, with a `SurfaceProducer` for the preview.
- **iOS and macOS:** AVFoundation. On iPhones with several back lenses, the
  virtual device of all of them: [Lenses and cameras](../camera/lenses).
- **Windows:** Media Foundation.
- **Linux:** V4L2 directly, and PipeWire where the app was built with its
  headers: [Setting up](./setting-up#linux).
- **Web:** the browser's camera, frames as `VideoFrame`s, processors in C built
  for WebAssembly in a worker: [WebAssembly on the web](../frames/wasm).
