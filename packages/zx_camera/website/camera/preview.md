# The preview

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
shown ([What the camera does](./state)), `camera.open().ignore()` is enough.
That is all there is to do:

- **The camera follows the app.** It stops when the app goes to the background
  and goes on when the app is back; so it does when a call or another app takes
  the camera. Nothing to do in `didChangeAppLifecycleState`.
- **The preview is upright** however the device is held, fills the space it is
  given (`fit`, `alignment`), and is a mirror image for a front camera. In a
  column or a list, where the space has no end, it takes the shape of the
  picture.
- **One camera runs at a time.** Opening a second `ZxCamera`, on a page pushed
  over the first, interrupts the first, which goes on when the second closes.

## What to open

What to open is a `ZxCameraConfig`: which camera, the size of the frames, how
many a second, whether the preview is mirrored, whether there is a preview at
all.

```dart
final camera = ZxCamera(
  const ZxCameraConfig(
    selector: ZxCameraSelector.front,
    resolution: ZxCameraResolution.hd,
    frameRate: ZxFrameRate(60),
  ),
);
```

| | Default | |
|---|---|---|
| `selector` | `ZxCameraSelector.back` | `front`, or `ZxCameraSelector.device(id)`: [Lenses and cameras](./lenses) |
| `resolution` | `ZxCameraResolution.fullHd` | `vga`, `hd`, `uhd`, or any size: the closest the camera has |
| `frameRate` | `ZxFrameRate(30)` | at most so many a second; `ZxFrameRate.range(min, max)` for a range |
| `mirror` | `ZxMirror.front` | `always` or `never` |
| `preview` | `true` | `false` for frames only, with no preview to draw |

`camera.configure` changes it while the camera is open, and the tasks on its
frames keep running through the change.

## Overlays

`overlayBuilder` draws over the picture, and gets its layout: where the
picture is on the screen, so that a tap or a result lands in the right place.

```dart
ZxCameraPreview(
  camera,
  overlayBuilder: (context, layout) => GestureDetector(
    onTapDown: (tap) => camera.focusAt(layout.toPicture(tap.localPosition)),
  ),
);
```

[Results on the screen](../frames/on-screen) puts what a processor found over
the preview the same way.
