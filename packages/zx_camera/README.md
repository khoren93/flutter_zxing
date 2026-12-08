# zx_camera

A camera for Flutter whose frames are read where they are in memory: by native
code on a thread of its own, by Dart in a background isolate, or as plain copies.
With a preview that stays smooth whatever is done with the frames, and the
controls of a camera app.

```dart
final camera = ZxCamera();
await camera.open();

// In the widget tree:
ZxCameraPreview(camera);

// On every frame, in a background isolate, without a copy:
final task = camera.process(meanBrightness);
task.results.listen(print);
```

| | Android | iOS | macOS | Windows | Linux | Web |
|---|---|---|---|---|---|---|
| Needs | Android 7 (API 24) | iOS 15 | macOS 12 | Windows 10 | a camera of V4L2, libjpeg | Chrome, Edge, Safari 16.4, Firefox 132 |
| Preview, frames, camera choice, resolution, frame rate | yes | yes | yes | yes | yes | yes |
| Zoom, torch, exposure | yes | yes | no | no | no | where the browser can |
| Focus on a point | yes | yes | where the camera can | no | no | Chrome |
| Lenses as one camera, with the zooms where they switch | where the device tells | yes | — | — | — | — |

Photos come in 0.2, video recording later. There is no audio.

## Why another camera

The `camera` plugin hands every frame to the main isolate as a copy. That is
simple, and it is the cost: on a Pixel 4a, 1080p frames 30 times a second take
1.7 processor cores more than the preview alone before anything is done with
them, and what is done with them then shares one thread with the UI.

`zx_camera` does not move frames. A frame stays in the buffer the camera wrote
it to, and the code that wants it comes to the frame:

- **A native processor** (C, C++, Rust: anything that makes C functions) runs on
  a thread of its own. No Dart code runs per frame; Dart gets only the results.
- **A Dart processor** runs in a background isolate and reads the pixels through
  `Uint8List` views or by address, for FFI libraries such as OpenCV.
- **`images()`** is a stream of copies, converted, cropped and scaled in native
  code first, for when simple is enough.

Each processor has its own pace: a slow one skips frames and slows down neither
the camera nor the preview nor the others. While nothing wants frames the camera
makes none, and the preview alone costs what a preview costs.

### Measured against `camera`

The example app measures both plugins on the same phone, one after the other,
doing the same work on every frame at 1080p and 30 frames a second. `zx_camera` ·
`camera` 0.12.2, profile builds, medians of 3 passes:

**Pixel 4a, Android 13**

| On every frame | CPU, % of a core | Frames done a second | Memory added, MB |
|---|---|---|---|
| Nothing: preview only | 41 · 44 | — | 17 · 3 |
| Frames delivered, no work | 54 · 219 | 30 · 30 | 10 · 167 |
| Mean brightness | 56 · 225 | 30 · 29 | 10 · 147 |
| Sobel edges | 75 · 203 | 30 · 27 | 10 · 114 |
| Box blur | 70 · 210 | 30 · 28 | 10 · 145 |
| Conversion to RGBA | 111 · 181 | 30 · 20 | 16 · 101 |
| OpenCV Canny | 127 · 216 | 30 · 22 | 21 · 143 |

**iPhone 17 Pro Max, iOS 27**

| On every frame | CPU, % of a core | Energy of the app, mW | Frames done a second |
|---|---|---|---|
| Nothing: preview only | 39 · 39 | 24 · 24 | — |
| Frames delivered, no work | 39 · 80 | 24 · 81 | 30 · 30 |
| Mean brightness | 41 · 82 | 26 · 84 | 30 · 30 |
| Sobel edges | 48 · 92 | 44 · 101 | 30 · 30 |
| Box blur | 43 · 86 | 32 · 92 | 30 · 30 |
| Conversion to RGBA | 64 · 65 | 80 · 423 | 30 · 30 |
| OpenCV Canny | 64 · 100 | 60 · 122 | 30 · 30 |

The same with real tasks, in OpenCV through `dartcv4`: medians of 2 passes,
each test begun on a cool phone.

**Pixel 4a, Android 13**

| On every frame | CPU, % of a core | Frames done a second | Memory added, MB |
|---|---|---|---|
| Faces, YuNet | 228 · 221 | 21 · 14 | 30 · 112 |
| QR codes, WeChat QR | 211 · 210 | 23 · 15 | 0 · 106 |
| A document's outline | 64 · 228 | 30 · 29 | 10 · 144 |
| Objects, NanoDet-Plus | 202 · 189 | 5 · 6 | 9 · 56 |
| Motion | 64 · 222 | 30 · 30 | 12 · 169 |
| Tracked points | 76 · 229 | 30 · 29 | 2 · 115 |
| ArUco markers | 131 · 218 | 30 · 25 | 13 · 115 |
| Sharpness | 57 · 221 | 30 · 29 | 7 · 138 |
| A color | 59 · 222 | 30 · 30 | 9 · 131 |

**iPhone 17 Pro Max, iOS 27**

| On every frame | CPU, % of a core | Energy of the app, mW | Frames done a second |
|---|---|---|---|
| Faces, YuNet | 108 · 99 | 223 · 1191 | 30 · 30 |
| QR codes, WeChat QR | 96 · 86 | 166 · 904 | 30 · 30 |
| A document's outline | 52 · 111 | 43 · 647 | 30 · 30 |
| Objects, NanoDet-Plus | 131 · 160 | 3618 · 3379 | 30 · 30 |
| Motion | 44 · 91 | 35 · 111 | 30 · 30 |
| Tracked points | 52 · 99 | 46 · 116 | 30 · 30 |
| ArUco markers | 71 · 117 | 80 · 164 | 30 · 30 |
| Sharpness | 44 · 92 | 33 · 104 | 30 · 30 |
| A color | 43 · 90 | 30 · 108 | 30 · 30 |

Where a frame's work takes longer than a frame, as faces, codes and objects do
on the Pixel, the processor is busy on both sides, and the frames column tells
how many frames the work got through.

How it was measured:

- The work is the same C function on both sides, and OpenCV through `dartcv4`.
  With `zx_camera` it runs in a native processor on the frame where it is
  (OpenCV: in a Dart processor in a background isolate). With `camera` the frame
  arrives in the main isolate as Dart bytes, is copied to native memory, which
  the function needs, and the function is called there. The example times that
  copy: 0.6 to 1.2 ms a frame on the Pixel.
- CPU is the processor time of the whole app over 25 seconds, after 5 seconds of
  warm-up, in percent of one core. Energy is what iOS itself counts for the app;
  Android has no such counter. Memory is how much the app holds during a run
  over what it held before the camera was opened. Diagnostics now let the
  phone cool down for up to 3 minutes before each test, as in the real tasks:
  a hot phone lowers its clocks, and its numbers.
- On the iPhone the system runs a lightly loaded thread on its efficiency cores,
  where the same work takes more processor time and far less energy: read the
  energy column there, not the CPU column.
- The numbers are those of these two phones on one day. Measure your own:
  the example app has the same runs behind a button, and `make perf
  DEVICE=<id>` in the repository runs them on a connected device and prints
  the table.

Size is not in the tables. It was measured apart, on three apps made with
`flutter create --empty` and built for release: an empty one, one with
`zx_camera` and one with `camera`. The arm64 APK grows by 0.73 MB with
`zx_camera` and by 1.04 MB with `camera`; the zipped `Runner.app` of iOS by
0.22 MB and 0.18 MB.

## Setting up

```yaml
dependencies:
  zx_camera: ^0.1.0
```

- **Android:** nothing. The plugin declares the camera permission.
- **iOS:** say why the app wants the camera, in `ios/Runner/Info.plist`:

  ```xml
  <key>NSCameraUsageDescription</key>
  <string>To scan the labels of parcels.</string>
  ```

- **macOS:** the same key in `macos/Runner/Info.plist`, and the camera in both
  `macos/Runner/*.entitlements`:

  ```xml
  <key>com.apple.security.device.camera</key>
  <true/>
  ```

  An iPhone nearby is a camera too (Continuity Camera) when `Info.plist` has

  ```xml
  <key>NSCameraUseContinuityCameraDeviceType</key>
  <true/>
  ```

  Without it, macOS still gives the iPhone, as a camera of an older kind, and
  logs a warning.

- **Windows:** nothing. Where the privacy settings keep the camera from
  desktop apps, the camera fails with `permissionDenied`, and
  `ZxCamera.openSettings` opens that page.
- **Linux:** libjpeg to build the app, for cameras that send JPEG:
  `sudo apt install libjpeg-dev` on Debian and Ubuntu,
  `sudo dnf install libjpeg-turbo-devel` on Fedora. The user needs to be
  allowed to open the camera's node in `/dev`: the desktop of most distributions
  allows the one at the computer, otherwise the user has to be in the group
  that owns it, often `video`. Without that, `checkPermission` says `blocked`,
  the camera fails with `permissionDenied`, and `ZxCamera.openSettings` fails
  with `unsupported`: Linux has no setting for it.

  With the headers of PipeWire too (`libpipewire-0.3-dev` on Debian and
  Ubuntu, `pipewire-devel` on Fedora), the app also reads the cameras that
  only libcamera drives, and in a Flatpak the cameras the desktop gives it.
  The app does not need PipeWire to run: it uses it where it is there.

  A Flatpak app gets the camera from the desktop, which asks the user once,
  when the app opens a camera or calls `requestPermission`. Until then
  `ZxCamera.devices` lists one camera that stands for all of them, and
  `checkPermission` says `denied`. The desktop keeps the answer: after a no,
  `requestPermission` says `blocked`, and only the privacy settings of the
  desktop allow the camera again.
- **Web:** nothing, but a page that browsers give the camera to: one on HTTPS,
  or on `localhost` while you develop. Where the user blocked the camera, the
  browser's own settings for the site allow it again: `ZxCamera.openSettings`
  cannot open them.

The core of the package is C, compiled by a build hook when the app is built:
it needs Flutter 3.41 or newer, and nothing beyond what Flutter itself needs to
build for the platform, but libjpeg on Linux. On the web the part of it that converts images comes
built for WebAssembly, in the package.

## A preview

```dart
class CameraPage extends StatefulWidget {
  const CameraPage({super.key});

  @override
  State<CameraPage> createState() => _CameraPageState();
}

class _CameraPageState extends State<CameraPage> {
  final camera = ZxCamera();

  @override
  void initState() {
    super.initState();
    camera.open().catchError((Object error) => debugPrint('$error'));
  }

  @override
  void dispose() {
    camera.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ZxCameraPreview(camera);
}
```

`open` asks the user for the camera if it has to. If the camera cannot be
opened it throws what `camera.value.error` tells as well: where the state is
shown, as below, `camera.open().ignore()` is enough. That is all there is to do:

- **The camera follows the app.** It stops when the app goes to the background
  and goes on when the app is back; so it does when a call or another app takes
  the camera. Nothing to do in `didChangeAppLifecycleState`.
- **The preview is upright** however the device is held, fills the space it is
  given (`fit`, `alignment`), and is a mirror image for a front camera. In a
  column or a list, where the space has no end, it takes the shape of the
  picture.
- **One camera runs at a time.** Opening a second `ZxCamera`, on a page pushed
  over the first, interrupts the first, which goes on when the second closes.

What to open is a `ZxCameraConfig`: which camera, the size of the frames, how
many a second, whether the preview is mirrored, whether there is a preview at
all. `camera.configure` changes it while the camera is open.

```dart
final camera = ZxCamera(
  const ZxCameraConfig(
    selector: ZxCameraSelector.front,
    resolution: ZxCameraResolution.hd,
    frameRate: ZxFrameRate(60),
  ),
);
```

## What the camera does

`ZxCamera` is a `ValueListenable<ZxCameraState>`: status, the device that is
open and what it can do, the size of the frames, zoom, torch, exposure, and why
the camera does not run if it does not.

```dart
ValueListenableBuilder(
  valueListenable: camera,
  builder: (context, state, _) => switch (state.status) {
    ZxCameraStatus.closed || ZxCameraStatus.opening => const SizedBox.shrink(),
    ZxCameraStatus.running => Text('${state.zoom}×'),
    ZxCameraStatus.paused => const Text('Paused'),
    ZxCameraStatus.interrupted => Text(switch (state.interruption) {
      ZxCameraInterruption.inUse => 'Another app uses the camera',
      ZxCameraInterruption.disconnected => 'Connect the camera again',
      _ => 'The camera will be back',
    }),
    ZxCameraStatus.failed => switch (state.error?.code) {
      ZxCameraErrorCode.permissionDenied => const TextButton(
        onPressed: ZxCamera.openSettings,
        child: Text('Allow the camera in the settings'),
      ),
      _ => TextButton(
        onPressed: () => camera.open().ignore(),
        child: const Text('Try again'),
      ),
    },
  },
);
```

The status follows from two things: what the app asked for (`open`, `pause`,
`resume`, `close`) and what the system allows. Whatever the system does in
between, the camera comes back to what the app asked for last. That is also
after `permissionDenied`, once the user allows the camera in the settings and
returns to the app.

## Controls

```dart
await camera.setZoom(2);
await camera.setTorch(true);
await camera.setExposureOffset(-1); // EV
await camera.focusAt(const Offset(0.5, 0.5)); // of the picture
await camera.resetFocus();
```

`state.device` tells what the camera can do: `minZoom` and `maxZoom`, the
`lensZooms` for zoom buttons (0.5, 1 and 4, for example), `hasTorch`,
`canFocus`, the limits of the exposure. Where several lenses work as one
camera, as on iPhones, they are one device and the zoom switches between them.

Tap to focus takes one line, because the preview knows where the picture is:

```dart
ZxCameraPreview(
  camera,
  overlayBuilder: (context, layout) => GestureDetector(
    onTapDown: (tap) => camera.focusAt(layout.toPicture(tap.localPosition)),
  ),
);
```

`ZxCamera.devices()` lists the cameras, `ZxCamera.deviceChanges` tells when one
is connected or disconnected, and `ZxCameraSelector.device(id)` opens a
particular one. A camera on a cable that is unplugged is `interrupted` with
`disconnected`, and goes on by itself when it is plugged in again.

## Frames

### In Dart, in a background isolate

```dart
double? meanBrightness(ZxFrame frame) {
  final plane = frame.planes.first; // Y: the brightness
  final bytes = plane.bytes; // the camera's buffer, not a copy
  var sum = 0;
  var count = 0;
  for (var y = 0; y < plane.height; y += 8) {
    final row = y * plane.bytesPerRow;
    for (var x = 0; x < plane.width; x += 8) {
      sum += bytes[row + x * plane.bytesPerPixel];
      count++;
    }
  }
  return sum / count / 255;
}

final task = camera.process(meanBrightness, maxRate: 10);
task.results.listen((brightness) => ...);
```

The function runs in an isolate of its own; what it returns arrives in
`task.results`. A frame is valid until the function completes, its future
included: keep `frame.convert(...)`, a copy, if you need pixels longer.

A processor with a state of its own (a model, a native handle) extends
`ZxFrameProcessor`: `start` and `stop` run in the isolate, and `receive` gets
what `task.send` sends. `Model` and `Detection` stand for your own here:

```dart
class Detector extends ZxFrameProcessor<List<Detection>> {
  late final Model _model;

  @override
  Future<void> start() async => _model = await Model.load();

  @override
  List<Detection> process(ZxFrame frame) {
    final image = frame.convert(
      ZxPixelFormat.rgb,
      width: 320,
      height: 320,
      upright: true,
    );
    return [
      for (final box in _model.run(image.bytes)) Detection(box, image.geometry),
    ];
  }

  @override
  void stop() => _model.close();
}

final task = camera.addProcessor(Detector.new);
```

`frame.crop` cuts out a part without a copy, `frame.convert` makes a copy in
another format, scaled and turned upright if asked, in native code. For FFI
libraries `package:zx_camera/ffi.dart` gives the address of a plane:
`plane.pointer`.

On the web there is no other isolate that could read the frames: processors in
Dart run in the app's own, on the page's main thread, with the same API. A slow
one slows down the app there; work that takes long belongs in a processor in
WebAssembly, below.

A task has `enabled`, `maxRate`, `send`, `stats` (frames processed and skipped,
time a frame, latency) and `cancel`. It belongs to the `ZxCamera`, not to the opened
camera: it keeps running when the camera is closed and opened again or
exchanged for another one.

### In native code

A native processor is a struct of C functions, described by one header,
[`src/include/zxc_processor.h`](src/include/zxc_processor.h): copy it into your
package, there is nothing to link. Your package builds its own C code, with a
build hook like [`example/hook/build.dart`](example/hook/build.dart), which
also names the library that `@Native` finds the function in.

```c
static void process(zxc_processor* self, const zxc_frame* frame,
                    zxc_context* context) {
  const double brightness = mean(&frame->planes[0]);
  context->emit(context, &brightness, sizeof brightness);
}
```

```dart
import 'package:zx_camera/ffi.dart';

@Native<Pointer<ZxcProcessor> Function()>()
external Pointer<ZxcProcessor> brightness_create();

final task = camera.addNativeProcessor(
  brightness_create(),
  decode: (result) =>
      ByteData.sublistView(result.bytes).getFloat64(0, Endian.host),
);
```

It runs on a thread of its own, on the frame where it is, and no Dart code runs
per frame. On Apple platforms the frame also carries its `CVPixelBuffer`, for
Vision, Core ML and Metal. The example has a complete one:
[`example/native/mean_brightness.c`](example/native/mean_brightness.c) and
[`example/lib/native_brightness.dart`](example/lib/native_brightness.dart).

### In WebAssembly, on the web

The same C runs on the web, built for WebAssembly instead, in a worker of its
own. The browser copies each frame once, off the main thread, straight into the
module's memory.

```sh
emcc -O3 -msimd128 brightness.c --no-entry -sSTANDALONE_WASM \
  -sALLOW_MEMORY_GROWTH -sALLOW_TABLE_GROWTH \
  -sEXPORTED_FUNCTIONS=_brightness_create,_malloc,_free -o brightness.wasm
```

```dart
final task = camera.addWasmProcessor(
  const ZxWasmModule.asset('packages/brightness/web/brightness.wasm'),
  create: 'brightness_create',
  decode: (result) =>
      ByteData.sublistView(result.bytes).getFloat64(0, Endian.little),
);
```

Put the `.wasm` in your package's assets; it is fetched and compiled once.
Results, `fail`, messages and the pace of the frames are as natively. A module
has no threads of its own there, and of WASI only the clocks, random numbers and
`fd_write` to the console. The example's brightness runs so on the web.

### As copies

```dart
camera
    .images(format: ZxPixelFormat.rgba, width: 320, upright: true, maxRate: 5)
    .listen((image) => ...); // image.bytes are yours to keep
```

Converted, cropped and scaled in native code before anything is copied to Dart.
A full HD color image is 8 MB: ask for what you need. No image is made while
the subscription is paused, so `await for` with a body that waits gets the
newest frame each time it comes back.

### Where a result is on the screen

Frames come as the sensor delivers them: usually landscape, never mirrored. A
`ZxFrameGeometry` goes with every frame and everything made of one (cropped,
scaled, turned upright) and can be sent between isolates with the results. The
preview's layout turns a place in a frame into a place on the screen:

```dart
ZxCameraPreview(
  camera,
  overlayBuilder: (context, layout) => StreamBuilder(
    stream: task.results,
    builder: (context, snapshot) => Stack(
      children: [
        for (final found in snapshot.data ?? const <Detection>[])
          Positioned.fromRect(
            rect: layout.frameRectToView(found.geometry, found.box),
            child: const Marker(),
          ),
      ],
    ),
  ),
);
```

And back: `layout.viewRectToPicture(window)` is the part of the picture behind
a window on the screen, to crop frames to. Outside of the widgets, where a
stream of images or a processor needs it, `onLayout` of the preview tells the
layout whenever it changes.

## Coming from `camera`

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

## Testing

`package:zx_camera/testing.dart` puts cameras made of nothing in the place of
the device's: they open, fail, get interrupted and deliver the frames a test
gives them, through the real core, to the real processors.

```dart
TestWidgetsFlutterBinding.ensureInitialized();
final cameras = ZxFakeCameras()..install();
addTearDown(cameras.uninstall);

final camera = ZxCamera();
addTearDown(camera.dispose);
await camera.open();
final task = camera.process(meanBrightness);
await task.started;
final brightness = task.results.first;
cameras.submit(frame);
expect(await brightness, closeTo(0.5, 0.01));
```

Frames are processed in native code and in other isolates, for which the time
of a `testWidgets` stands still: wait for results in `tester.runAsync` there.

## What to know

- A processor that holds frames for long takes them from the others: the camera
  has a few buffers. `camera.stats.lost` counts the frames lost that way.
- Android, and Linux in a Flatpak, tell that the user blocked the camera only
  after `ZxCamera.requestPermission`, not on `checkPermission`.
- On a computer the camera keeps running while the app's windows are hidden or
  behind others.
- Linux: the plugin reads cameras through V4L2, which webcams of USB have,
  in frames of YUV, RGB or MJPEG. Cameras that give none of them, such as the
  infrared ones of face login, are not listed. Cameras that only libcamera
  drives, such as those on the camera port of a Raspberry Pi and in some
  laptops, come through PipeWire, where its plugin for libcamera is installed,
  and the app was built with the headers of PipeWire.
- iPad: in Split View and Slide Over the camera runs where iPadOS allows it,
  and is `interrupted` with `multitasking` where it does not.
- Browsers give the frames in their own formats: YUV (`nv12` or `i420`) in
  Chrome, and RGBA or BGRA in some. Read `frame.format`, or `convert`.
- Firefox gives a page that is not cross-origin isolated a clock of about a
  millisecond: the times of `task.stats` are that coarse there.

## The example

[`example/`](example) is a camera app that shows all of it: the preview and the
controls, three processors at once at their own paces, a window on the screen
that frames are cropped to, the cameras of the device, and the measurements
above, against the `camera` plugin, on your own device. Besides the pixel work
of the tables it does nine real tasks with OpenCV on both plugins, each with
what it found drawn over the preview: faces, QR codes, a document, objects,
motion, tracked points, ArUco markers, sharpness and a color. Their networks
are not in the package: `make camera-models` in the repository downloads them.
On the web it compares the pixel work, in Dart for both plugins, with
`camera_web`; the real tasks are not on the web yet.
[`example/lib/api_tour.dart`](example/lib/api_tour.dart) is the API in nine
short scenarios.
