// The comparison's OpenCV work: Canny edges, over pixels in native memory.
import 'dart:ffi';

import 'package:dartcv4/dartcv.dart' as cv;

/// Finds edges with OpenCV, keeping its output from frame to frame.
class Canny {
  final cv.Mat _edges = cv.Mat.empty();

  /// The share of edge pixels of the gray picture at [y]: [width] by
  /// [height], [stride] bytes a row. Reads it where it is.
  double run(Pointer<Uint8> y, int width, int height, int stride) {
    // OpenCV takes no row stride here: a Mat as wide as the stride, and the
    // picture in it.
    final whole = cv.Mat.fromBuffer(
      height,
      stride,
      cv.MatType.CV_8UC1,
      y.cast(),
    );
    final picture = whole.region(cv.Rect(0, 0, width, height));
    try {
      cv.canny(picture, 50, 150, edges: _edges);
      return cv.countNonZero(_edges) / (width * height);
    } finally {
      picture.dispose();
      whole.dispose();
    }
  }

  /// Frees OpenCV's memory.
  void dispose() => _edges.dispose();
}
