// The zx_camera API in nine scenarios. Checked by the analyzer, so the usage
// shown here cannot drift from the real signatures.
// ignore_for_file: avoid_print, public_member_api_docs, unreachable_from_main

import 'dart:ffi';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:zx_camera/ffi.dart';
import 'package:zx_camera/zx_camera.dart';

void main() => runApp(const MaterialApp(home: CameraPage()));

// 1. A preview.
class CameraPage extends StatefulWidget {
  const CameraPage({super.key});

  @override
  State<CameraPage> createState() => _CameraPageState();
}

class _CameraPageState extends State<CameraPage> {
  final ZxCamera camera = ZxCamera();

  @override
  void initState() {
    super.initState();
    camera.open().catchError((Object error) => print(error));
  }

  @override
  void dispose() {
    camera.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ZxCameraPreview(camera);
}

// 2. What the camera does, in the UI.
Widget status(ZxCamera camera) => ValueListenableBuilder(
  valueListenable: camera,
  builder: (context, state, _) => switch (state.status) {
    ZxCameraStatus.closed || ZxCameraStatus.opening => const SizedBox.shrink(),
    ZxCameraStatus.running => Text('${state.zoom}×'),
    ZxCameraStatus.paused => const Text('Paused'),
    ZxCameraStatus.interrupted => Text(switch (state.interruption) {
      ZxCameraInterruption.inUse => 'Another app uses the camera',
      _ => 'The camera will be back',
    }),
    ZxCameraStatus.failed => switch (state.error?.code) {
      ZxCameraErrorCode.permissionDenied => const TextButton(
        onPressed: ZxCamera.openSettings,
        child: Text('Allow the camera in the settings'),
      ),
      _ => TextButton(onPressed: camera.open, child: const Text('Try again')),
    },
  },
);

// 3. Controls.
Widget controls(ZxCamera camera) => ValueListenableBuilder(
  valueListenable: camera,
  builder: (context, state, _) => Row(
    children: [
      for (final zoom in state.device?.lensZooms ?? const <double>[])
        TextButton(
          onPressed: () => camera.setZoom(zoom),
          child: Text('$zoom×'),
        ),
      if (state.device?.hasTorch ?? false)
        IconButton(
          onPressed: () => camera.setTorch(!state.torch),
          icon: Icon(state.torch ? Icons.flash_on : Icons.flash_off),
        ),
      IconButton(
        onPressed: () => camera.configure(
          camera.config.copyWith(
            selector: state.device?.facing == ZxCameraFacing.front
                ? ZxCameraSelector.back
                : ZxCameraSelector.front,
          ),
        ),
        icon: const Icon(Icons.cameraswitch),
      ),
    ],
  ),
);

// 4. Tap to focus.
Widget tapToFocus(ZxCamera camera) => ZxCameraPreview(
  camera,
  overlayBuilder: (context, layout) => GestureDetector(
    onTapDown: (tap) => camera.focusAt(layout.toPicture(tap.localPosition)),
  ),
);

// 5. Process frames in Dart, in the background, without copies.
double? meanBrightness(ZxFrame frame) {
  final plane = frame.planes.first;
  final bytes = plane.bytes;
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

Widget brightness(ZxFrameTask<double> task) => StreamBuilder(
  stream: task.results,
  builder: (context, snapshot) => LinearProgressIndicator(value: snapshot.data),
);

ZxFrameTask<double> startBrightness(ZxCamera camera) =>
    camera.process(meanBrightness, maxRate: 10);

// 6. A model with a state of its own, and what it finds on the screen.
class Detection {
  const Detection(this.box, this.geometry);

  final Rect box;
  final ZxFrameGeometry geometry;
}

class Detector extends ZxFrameProcessor<List<Detection>> {
  double _threshold = 0.5;

  @override
  Future<void> start() async {
    // Load the model here: in the isolate where it runs.
  }

  @override
  List<Detection> process(ZxFrame frame) {
    final image = frame.convert(
      ZxPixelFormat.rgb,
      width: 320,
      height: 320,
      upright: true,
    );
    return [
      for (final (box, score) in _run(image.bytes))
        if (score > _threshold) Detection(box, image.geometry),
    ];
  }

  @override
  void receive(Object? message) {
    if (message is double) {
      _threshold = message;
    }
  }

  List<(Rect, double)> _run(Uint8List rgb) => const [];
}

Widget detections(ZxCamera camera, ZxFrameTask<List<Detection>> task) =>
    ZxCameraPreview(
      camera,
      overlayBuilder: (context, layout) => StreamBuilder(
        stream: task.results,
        builder: (context, snapshot) => Stack(
          children: [
            for (final found in snapshot.data ?? const <Detection>[])
              Positioned.fromRect(
                rect: layout.frameRectToView(found.geometry, found.box),
                child: const Placeholder(),
              ),
          ],
        ),
      ),
    );

Future<void> tuneDetector(ZxCamera camera) async {
  final task = camera.addProcessor(Detector.new);
  task.send(0.7);
  task.enabled = false;
  print('${task.stats.processed} frames, ${task.stats.processingTime} each');
  await task.cancel();
}

// 7. A native processor: no copies and no Dart code per frame.
@Native<Pointer<ZxcProcessor> Function()>()
external Pointer<ZxcProcessor> mean_brightness_create(); // ignore: non_constant_identifier_names

ZxFrameTask<double> startNativeBrightness(ZxCamera camera) =>
    camera.addNativeProcessor(
      mean_brightness_create(),
      decode: (result) =>
          ByteData.sublistView(result.bytes).getFloat64(0, Endian.host),
    );

// 8. Native libraries from Dart: the pixels by address.
typedef EdgesNative = Void Function(Pointer<Uint8>, Int32, Int32, Int32);

@Native<EdgesNative>()
external void find_edges(Pointer<Uint8> y, int width, int height, int stride); // ignore: non_constant_identifier_names

bool edges(ZxFrame frame) {
  final y = frame.planes.first;
  find_edges(y.pointer, y.width, y.height, y.bytesPerRow);
  return true;
}

// 9. Copies, the simple way: what the preview shows, small and upright.
Stream<ZxImage> thumbnails(ZxCamera camera, ZxPreviewLayout layout) =>
    camera.images(crop: layout.visible, width: 160, upright: true, maxRate: 2);
