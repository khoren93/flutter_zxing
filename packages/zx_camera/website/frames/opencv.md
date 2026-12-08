# With OpenCV

`package:zx_camera/ffi.dart` gives the address of each plane, `plane.pointer`:
an OpenCV `Mat` over it reads the frame in the camera's own buffer. Here with
[`dartcv4`](https://pub.dev/packages/dartcv4), in a background isolate:

```dart
import 'package:dartcv4/dartcv.dart' as cv;
import 'package:zx_camera/ffi.dart';
import 'package:zx_camera/zx_camera.dart';

class Edges extends ZxFrameProcessor<double> {
  final cv.Mat _edges = cv.Mat.empty();

  @override
  double process(ZxFrame frame) {
    final y = frame.planes.first; // the gray picture of a YUV frame
    final rows = cv.Mat.fromBuffer(
      y.height,
      y.bytesPerRow,
      cv.MatType.CV_8UC1,
      y.pointer.cast(),
    );
    final gray = rows.region(cv.Rect(0, 0, y.width, y.height));
    try {
      cv.canny(gray, 50, 150, edges: _edges);
      return cv.countNonZero(_edges) / (y.width * y.height);
    } finally {
      gray.dispose();
      rows.dispose();
    }
  }

  @override
  void stop() => _edges.dispose();
}

final task = camera.addProcessor(Edges.new);
```

::: warning Not part of the package
`zx_camera` finds no faces, codes or documents itself. It gives the frames,
and what is done with them is yours. The tasks of the example app are there to
compare the plugins on real work.
:::

No byte of the frame is copied, and the UI isolate does nothing per frame:
that is where the CPU, memory and energy of the
[measurements](../more/measurements) go. To compare the two plugins on real
work, the example app does nine tasks this way: faces (YuNet), QR codes
(WeChat QR), a document's outline, objects (NanoDet-Plus), motion, tracked
points, ArUco markers, sharpness and a color.

## Colour pictures

The planes of a camera frame are YUV: the first one, Y, is the gray picture
above. For colour work, `frame.convert(ZxPixelFormat.rgb, width: 320,
upright: true)` makes a small upright copy in native code first, which is
yours to keep. OpenCV wants BGR where it gives RGB:
`cv.cvtColor(mat, cv.COLOR_RGB2BGR)`, or swap the channels in the network's
input.

## Where the time goes

The work is the same code on both plugins; what differs is how the frame gets
to it. One 1080p frame, edges with Sobel, on an iPhone 17 Pro Max: CPU time
beyond the preview, in ms, as the example's "Where time goes" counts it
(medians of 3 passes):

| Of one frame | `zx_camera` | `camera` |
|---|---|---|
| The frame to the code | 0.15 | 17.7 |
| A copy to native memory, for C or OpenCV | — | 0.26 |
| The work | 2.51 | 1.50 |
| **All of it** | **2.66** | **19.5** |

The work is what remains of a frame's time after the rest, so it moves with
the cores and clocks the system chose; getting the frame is the part that
differs.

With `camera` the frame arrives in the main isolate as Dart bytes, and has to
be copied to native memory, which OpenCV needs. [Measurements](../more/measurements)
has the whole comparison.

## Models and networks

Networks for OpenCV's `dnn` module, YuNet, NanoDet or WeChat QR, are files the
app loads once, in `start` of the processor: it runs in the isolate, so the
network lives there and is never sent between isolates. The example app keeps
its networks out of the package, and downloads them with `make camera-models`.
