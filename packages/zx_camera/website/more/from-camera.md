# Coming from camera

The same things with the `camera` plugin and with `zx_camera`. What `zx_camera`
adds has no line here: processors on frames without copies, several at their
own paces, the lenses of a phone as one camera, and a camera that comes back
by itself.

| `camera` | `zx_camera` |
|---|---|
| `availableCameras()` | `ZxCamera.devices()` |
| `CameraController(description, preset)`, `initialize()` | `ZxCamera(ZxCameraConfig(...))`, `open()` |
| `CameraPreview(controller)` | `ZxCameraPreview(camera)` |
| `controller.value` | `camera.value`, a `ZxCameraState` |
| `startImageStream(onImage)` | `camera.process(function)` for work on frames, `camera.images()` for copies |
| `stopImageStream()` | `task.cancel()`, or cancel the subscription |
| `CameraImage.planes[i].bytes`, a copy | `ZxFrame.planes[i].bytes`, the buffer itself, valid during the call |
| `setZoomLevel`, `getMinZoomLevel`, `getMaxZoomLevel` | `setZoom`, `state.device.minZoom`, `maxZoom`, `lensZooms` |
| `setFlashMode(FlashMode.torch)` | `setTorch(true)` |
| `setFocusPoint`, `setExposurePoint` | `focusAt(layout.toPicture(tap))` |
| `setExposureOffset` | `setExposureOffset` |
| `pausePreview`, `resumePreview` | `pause`, `resume`: the camera itself stops |
| Disposing and creating the controller in `didChangeAppLifecycleState` | nothing: the camera follows the app |
| `lockCaptureOrientation`, turning the preview | nothing: the preview is upright; `frame.geometry.rotation` for the frames |
| `takePicture`, `startVideoRecording` | not yet: photos in 0.2 |

Two things differ in kind. A function for `process` runs in another isolate: it
is a top-level or static function, and its results are what can be sent between
isolates. And frames are not rotated for you: read `frame.geometry`, or ask
`convert` and `images` for an `upright` copy.
