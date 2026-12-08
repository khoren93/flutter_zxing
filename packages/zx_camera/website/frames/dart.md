# Processors in Dart

A processor runs on the frames in a background isolate of its own, reads their
pixels where the camera wrote them, and sends its results to the app. A slow
one skips frames and slows down neither the camera nor the preview nor the
others.

## A function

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
task.results.listen((brightness) => debugPrint('$brightness'));
```

The function runs in an isolate of its own; what it returns arrives in
`task.results`. A frame is valid until the function completes, its future
included: keep `frame.convert(...)`, a copy, if you need pixels longer.

## A processor with a state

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
another format, scaled and turned upright if asked, in native code.

## On the web

On the web there is no other isolate that could read the frames: processors in
Dart run in the app's own, on the page's main thread, with the same API. A slow
one slows down the app there; work that takes long belongs in a processor in
[WebAssembly](./wasm).

## Tasks

A task has `enabled`, `maxRate`, `send`, `stats` (frames processed and skipped,
time a frame, latency) and `cancel`. It belongs to the `ZxCamera`, not to the opened
camera: it keeps running when the camera is closed and opened again or
exchanged for another one.
