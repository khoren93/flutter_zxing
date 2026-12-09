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
| `resolution` | `ZxCameraResolution.fullHd` | `vga`, `hd`, `uhd`, or any size, in landscape: the closest the camera has. A camera with an upright sensor, such as the front camera of an iPhone 17, gives it upright: `state.geometry` tells |
| `frameRate` | `ZxFrameRate(30)` | at most so many a second; `ZxFrameRate.range(min, max)` for a range. Safari of iOS gives 60 only up to `hd`, and 30 above it |
| `mirror` | `ZxMirror.front` | `always` or `never` |
| `preview` | `true` | `false` for frames only, with no preview to draw |
| `matchPreviewColors` | `true` | `false` where the colors of the preview do not matter: see below |

`camera.configure` changes it while the camera is open, and the tasks on its
frames keep running through the change.

### Colors of the preview on iOS

Flutter draws every frame of the camera with the BT.601 colors of standard
video, while iPhones give frames of HD and more in BT.709. Drawn as they are,
saturated colors would look dull: red at 229 of 255 instead of 250. So on iOS
16 and newer each such frame is copied for the preview in BT.601, on the GPU,
which costs about 2 mW and 2 % of a core on an iPhone 17 Pro Max. The frames
for processors are left as they are, and their colors are right either way.
`matchPreviewColors: false` saves that, for an app whose preview only has to
show where the camera looks. Macs give such frames themselves, and Android,
Windows, Linux and the web draw their colors as they are.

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
