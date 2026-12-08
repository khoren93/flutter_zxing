# Quick start

`zx_camera` is a camera for Flutter whose frames are read where they are in
memory: by native code on a thread of its own, by Dart in a background
isolate, or as plain copies. The preview stays smooth whatever is done with
the frames.

## Add the package

```sh
flutter pub add zx_camera:^%VERSION%
```

On iOS and macOS the app says why it wants the camera, and on Linux it needs
libjpeg to build: [Setting up](./setting-up) has what each platform needs.

## Show the camera

A `ZxCamera` is the camera, `ZxCameraPreview` shows it:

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
    camera.open().ignore();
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

`open` asks the user for the camera if it has to. From then on the camera
follows the app: it stops in the background and goes on when the app is back.

## Work on every frame

A function for `process` runs in a background isolate on each frame, and what
it returns arrives in `task.results`:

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

void watch(ZxCamera camera) {
  final task = camera.process(meanBrightness, maxRate: 10);
  task.results.listen((brightness) => debugPrint('$brightness'));
}
```

The frame is not copied to the isolate: `plane.bytes` is a view of the
camera's own buffer, valid while the function runs. `maxRate` holds the task
to ten frames a second; without it, it takes every frame it can keep up with.

## Where next

- [The preview](../camera/preview): what to open, and how the preview fits.
- [Processors in Dart](../frames/dart): processors with a state, and tasks.
- [With OpenCV](../frames/opencv): a `Mat` over the camera's buffer.
- [Native processors](../frames/native): C, C++ or Rust on a thread of their
  own.
- [Coming from camera](../more/from-camera): the same things, side by side.
