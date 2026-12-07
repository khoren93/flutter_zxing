// The brightness on the web: mean_brightness.c in Dart, until processors in
// WebAssembly.
import 'package:zx_camera/zx_camera.dart';

/// How it runs, in words.
const brightnessDetail = 'Dart, main thread · no copy';

/// Mean brightness of the frames of [camera].
ZxFrameTask<double> addBrightness(ZxCamera camera) =>
    camera.process(_brightness);

double? _brightness(ZxFrame frame) {
  final plane = frame.planes.first;
  final bytes = plane.bytes;
  final packed = plane.bytesPerPixel;
  var sum = 0;
  var count = 0;
  for (var y = 0; y < plane.height; y += 2) {
    final row = y * plane.bytesPerRow;
    for (var x = 0; x < plane.width; x += 2) {
      // Y, or green of RGBA: near enough to brightness.
      sum += bytes[row + x * packed + (packed == 4 ? 1 : 0)];
      count++;
    }
  }
  return count == 0 ? null : sum / count / 255;
}
