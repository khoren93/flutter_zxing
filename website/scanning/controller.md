# The controller

`ScannerController` drives the camera of a `BarcodeScanner` and decodes its
frames: as fast as the camera delivers them, one at a time, in the
background. Without a controller of your own, `BarcodeScanner` makes one.
Create yours once, in a `State`, not in `build`, and `dispose()` it with the
`State`.

```dart
final controller = ScannerController(
  formats: {BarcodeFormat.qrCode},
  detection: DetectionMode.distinct,
  scanWindow: const ScanWindow.centered(width: 0.7),
);

Widget scanner() => BarcodeScanner(controller: controller);

void listen() {
  controller.barcodes.listen((capture) => print(capture.barcode.text));
}
```

| Setting | Default | What it does |
|---|---|---|
| `formats` | all | The formats to look for; fewer decode faster |
| `options` | `ReaderOptions.camera()` | Search strategies per frame, see [Reader options](../reading/options) |
| `detection` | `DetectionMode.distinct` | When a code is reported, below |
| `scanWindow` | `ScanWindow.centered()` | The part of the preview that is decoded |
| `maxBarcodes` | 1 | How many codes to look for per frame; `null` for all |
| `repeatAfter` | 1 second | How long a code must be out of view before `distinct` reports it again |
| `facing` | `CameraFacing.back` | The side whose main camera opens |
| `camera` | none | The id of a camera to open instead, from `availableCameras()` |
| `mirror` | `PreviewMirror.auto` | Whether the preview is a mirror image, below |
| `resolution` | `CameraResolution.hd` | About 1280×720; `sd` and `fullHd` too |
| `autoStart` | `true` | Open the camera when the scanner is shown |
| `stopInBackground` | `true` | Release the camera while the app is in the background |
| `initialZoom` | none | A zoom to start at, such as 2 for small codes |
| `torch` | `false` | Start with the torch on |

`formats`, `options`, `detection`, `scanWindow`, `maxBarcodes`,
`repeatAfter` and `mirror` can change while the camera runs. `ScannerController.fromTemplate(template)` takes the
camera settings of a template, for a controller of your own under a
template's screen.

## When a code is reported

| `DetectionMode` | Reports |
|---|---|
| `distinct` | Each code once. Again after it has been out of view for `repeatAfter` (1 second by default), and after `resume()`. |
| `continuous` | Every frame with a code, about 30 times per second |
| `once` | The first code, then decoding pauses until `resume()` |

`maxBarcodes: 1` stops at the first code in a frame, which is several times
faster on a frame with a code. Raise it, or pass `null`, to read shelves or
several labels at once.

## The scan window

Only the scan window of each frame is decoded.

```dart
const ScanWindow square = ScanWindow.centered(); // 70% of the width, square
const ScanWindow label = ScanWindow.centered(width: 0.9, aspectRatio: 3);
const ScanWindow high = ScanWindow.centered(alignment: Alignment(0, -0.5));
const ScanWindow tablet = ScanWindow.centered(maxWidth: 320); // at most 320 px wide
const ScanWindow all = ScanWindow.full();
final ScanWindow mine = ScanWindow.fromRect(const Rect.fromLTWH(0.1, 0.2, 0.8, 0.3));
```

`width` is a fraction of the preview width and `aspectRatio` is width over
height. On a preview too low for it, such as a phone in landscape, the
window shrinks to take the same fraction of the height. `maxWidth` caps the
width in logical pixels, so that on a tablet or a desktop the window stays
the size of a code rather than 70% of a large screen.

The window is decoded as a rectangle. A template's theme draws it round
or as its brackets alone, in your colours: see
[The window and the scrim](./theming#the-window-and-the-scrim).

## State

The controller is a `ValueNotifier<ScannerState>`: listen to it, or use a
`ValueListenableBuilder`, for the camera status, the torch, the zoom and
errors.

```dart
Widget status(ScannerController controller) => ValueListenableBuilder<ScannerState>(
  valueListenable: controller,
  builder: (context, state, _) => switch (state.status) {
    ScannerStatus.starting => const Text('Starting the camera'),
    ScannerStatus.error => Text('${state.error}'),
    _ => Text('Zoom ${state.zoom}×, torch ${state.torch.name}'),
  },
);
```

| `ScannerState` | What it is |
|---|---|
| `status` | `idle`, `starting`, `running`, `paused` or `error` |
| `error` | The `ScannerException` when the status is `error` |
| `interruption` | A `CameraInUseException` while another app holds the open camera; the scanner goes on by itself when it is free, and `BarcodeScanner` shows it as an error meanwhile |
| `torch` | `TorchState.unavailable`, `off` or `on` |
| `zoom`, `minZoom`, `maxZoom` | The zoom and its range; below 1 is an ultra-wide lens |
| `lensZooms` | The zooms of the lenses on this side, such as 0.5, 1 and 4 |
| `focusLocked` | Whether focus and exposure are held on a place |
| `facing`, `canSwitchCamera` | The side in use, and whether there is a camera on the other side |
| `camera` | The camera open now, a `ScannerCamera` |
| `mirrored` | Whether the preview shows a mirror image |
| `previewSize` | The size of the camera preview |

## Start, pause and stop

```dart
Future<void> handle(ScannerController controller, BarcodeCapture capture) async {
  await controller.pause(); // the preview runs, frames and decoding stop
  print(capture.barcode.text);
  await controller.resume(); // with distinct, codes in view are reported anew
}
```

`stop()` releases the camera, `start()` opens it again. The camera also
stops while the app is in the background (`stopInBackground`) and while the
scanner is hidden, such as on another tab.

## Zoom, torch and focus

```dart
Future<void> controls(ScannerController controller) async {
  await controller.toggleTorch();
  await controller.setZoom(2);
  await controller.switchCamera();
  await controller.setFocusPoint(const Offset(0.5, 0.5));
  await controller.setFocusPoint(const Offset(0.5, 0.5), lock: true);
  await controller.resetFocus();
}
```

`setZoom` clamps to the camera's range. Where a phone joins its lenses in
one camera, the lens changes as the zoom passes `ScannerState.lensZooms`
(0.5, 1 and 4 on an iPhone 17 Pro), and an iPhone moves to the ultra-wide
lens by itself when a code is too close for the main one to focus.
`ZoomButtons` offers the lenses.

`setFocusPoint` takes a point in the preview, from 0 to 1 on both axes.
`BarcodeScanner` calls it on a tap. With `lock: true`, focus and exposure
stay on that place until `resetFocus()` or another focus, whatever the scene
does, where the camera can hold them; `ScannerState.focusLocked` tells.
`BarcodeScanner` locks on a long press and shows a pill that unlocks;
`FocusLockButton` is that pill for a custom overlay.
Where the camera cannot focus on a point, it does nothing.

## Choosing a camera

`switchCamera()` turns between the back and front cameras. To pick a
camera by its name, such as a second webcam, list them:

```dart
Future<void> useWebcam(ScannerController controller) async {
  final cameras = await ScannerController.availableCameras();
  // FaceTime HD Camera, USB Camera...
  await controller.selectCamera(cameras.last);
}
```

| `ScannerCamera` | What it is |
|---|---|
| `id` | Stays the same for the same camera: save it, and open it next time with `ScannerController(camera: id)` |
| `name` | The system's name, to show in a menu; `null` on iPhones and Android phones, whose cameras are named by their side |
| `facing` | `back`, `front`, or `null` for an external camera |

Phones list the main camera of each side: their ultra-wide and telephoto
cameras are reached by zooming. Computers and browsers list every camera;
a browser shows their names only once the user has allowed the camera. A
camera that is gone when it opens (unplugged) gives way to the main camera
of its side, and `switchCamera` goes back to choosing by side.

## Mirror image

Front cameras and computer webcams show a mirror image, as a mirror would
(`PreviewMirror.auto`). `PreviewMirror.off` shows the scene as it is, for a
webcam pointed at a desk; `on` mirrors any camera. Only the picture on
screen changes, and the outlines of the codes with it: codes are read the
same way.

```dart
final controller = ScannerController(mirror: PreviewMirror.off);
```

## Photos and frames

`readImage` reads an image file, such as a photo from the gallery, with the
controller's formats, and reports it like a camera frame: `onDetect` and the
templates see it too.

```dart
Future<void> fromGallery(ScannerController controller, Uint8List photo) async {
  final BarcodeCapture? capture = await controller.readImage(photo);
  if (capture == null) print('No code in the photo');
}
```

A `BarcodeCapture` has every code of the frame (`barcodes`), the first one
(`barcode`), the frame size and time. `capture.snapshot()` cuts a code out
of the frame or photo and straightens it, as an image;
`controller.lastFrameImage()` gives the last decoded frame. Both make a new
`ui.Image` each time, which you dispose.

```dart
Future<void> keep(BarcodeCapture capture) async {
  final ui.Image? image = await capture.snapshot();
  // Show or save it, then:
  image?.dispose();
}
```
