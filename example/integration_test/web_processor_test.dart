// The engine's zx_camera processor built for WebAssembly, in the browser:
// zx_camera's test cameras hand it corpus frames in every format and turn,
// and the browser's fake camera runs it on its own frames. Built with
// dart2js and dart2wasm, in Chrome and Firefox:
//
//   make web-test   (tool/web_processor_test.py)
@TestOn('browser')
library;

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/flutter_zxing.dart';
import 'package:flutter_zxing/src/engine/engine.dart';
import 'package:flutter_zxing/src/engine/engine_protocol.dart';
import 'package:flutter_zxing/src/scanning/camera/fzx_camera_task.dart';
import 'package:flutter_zxing/src/scanning/camera/fzx_processor.dart';
import 'package:integration_test/integration_test.dart';
import 'package:zx_camera/testing.dart';
import 'package:zx_camera/zx_camera.dart';

const List<ZxPixelFormat> _formats = <ZxPixelFormat>[
  ZxPixelFormat.gray,
  ZxPixelFormat.yuv420,
  ZxPixelFormat.nv12,
  ZxPixelFormat.nv21,
  ZxPixelFormat.i420,
  ZxPixelFormat.rgba,
  ZxPixelFormat.bgra,
];

/// The pixels of an image file, RGBA and gray.
Future<(Uint8List, Uint8List, int, int)?> _pixels(Uint8List file) async {
  try {
    final ui.Codec codec = await ui.instantiateImageCodec(file);
    final ui.Image image = (await codec.getNextFrame()).image;
    final ByteData data = (await image.toByteData())!;
    final Uint8List rgba = data.buffer.asUint8List();
    final Uint8List gray = Uint8List(image.width * image.height);
    for (int i = 0; i < gray.length; i++) {
      gray[i] =
          (rgba[i * 4] * 77 + rgba[i * 4 + 1] * 150 + rgba[i * 4 + 2] * 29) >>
          8;
    }
    final (int, int) size = (image.width, image.height);
    image.dispose();
    return (rgba, gray, size.$1, size.$2);
  } on Object {
    return null; // A format the browser cannot decode.
  }
}

/// [gray] (or [rgba]) as a frame of [format].
ZxFrame _frame(
  ZxPixelFormat format,
  Uint8List rgba,
  Uint8List gray,
  int width,
  int height,
  int rotation,
  bool mirrored,
) {
  final ZxFrameGeometry geometry = ZxFrameGeometry(
    width: width,
    height: height,
    rotation: rotation,
    mirrored: mirrored,
  );
  final int cw = (width + 1) ~/ 2, ch = (height + 1) ~/ 2;
  ZxPlane y() =>
      ZxPlane(bytes: gray, width: width, height: height, bytesPerRow: width);
  ZxPlane chroma() => ZxPlane(
    bytes: Uint8List(cw * ch)..fillRange(0, cw * ch, 128),
    width: cw,
    height: ch,
    bytesPerRow: cw,
  );

  List<ZxPlane> planes;
  switch (format) {
    case ZxPixelFormat.gray:
      planes = <ZxPlane>[y()];
    case ZxPixelFormat.nv12 || ZxPixelFormat.nv21:
      final Uint8List uv = Uint8List(cw * ch * 2)
        ..fillRange(0, cw * ch * 2, 128);
      ZxPlane half(int offset) => ZxPlane(
        bytes: Uint8List.sublistView(uv, offset),
        width: cw,
        height: ch,
        bytesPerRow: cw * 2,
        bytesPerPixel: 2,
      );
      planes = <ZxPlane>[y(), half(0), half(1)];
    case ZxPixelFormat.rgba || ZxPixelFormat.bgra:
      final Uint8List bytes = Uint8List.fromList(rgba);
      if (format == ZxPixelFormat.bgra) {
        for (int i = 0; i < bytes.length; i += 4) {
          final int r = bytes[i];
          bytes[i] = bytes[i + 2];
          bytes[i + 2] = r;
        }
      }
      planes = <ZxPlane>[
        ZxPlane(
          bytes: bytes,
          width: width,
          height: height,
          bytesPerRow: width * 4,
          bytesPerPixel: 4,
        ),
      ];
    default:
      planes = <ZxPlane>[y(), chroma(), chroma()];
  }
  return ZxFrame(format: format, geometry: geometry, planes: planes);
}

String _describe(List<Barcode> barcodes) => <String>[
  for (final Barcode b in barcodes)
    '${b.format.name} ${b.text} ${b.position.bounds}',
].join('; ');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('reads the corpus as the engine does', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      final ZxFakeCameras cameras = ZxFakeCameras()..install();
      final ZxCamera camera = ZxCamera();
      try {
        await camera.open();
        final ZxFrameTask<FzxCameraResult> task = addFzxProcessor(camera);
        await task.started;
        task.send(fzxCameraSettings(const EngineReadOptions(), samples: true));
        final StreamIterator<FzxCameraResult> results =
            StreamIterator<FzxCameraResult>(task.results);

        final AssetManifest manifest = await AssetManifest.loadFromAssetBundle(
          rootBundle,
        );
        final List<String> files =
            manifest
                .listAssets()
                .where(
                  (String a) =>
                      a.startsWith('assets/fixtures/corpus/') &&
                      (a.endsWith('.png') || a.endsWith('.jpg')),
                )
                .toList()
              ..sort();
        int frames = 0, found = 0;
        // Each file in the next format and turn.
        for (int i = 0; i < files.length; i++) {
          final (Uint8List, Uint8List, int, int)? pixels = await _pixels(
            (await rootBundle.load(files[i])).buffer.asUint8List(),
          );
          if (pixels == null) {
            continue;
          }
          final (Uint8List rgba, Uint8List gray, int w, int h) = pixels;
          final ZxPixelFormat format = _formats[frames % _formats.length];
          final int rotation = (frames ~/ _formats.length) % 4 * 90;
          final bool mirrored = frames % 2 == 1;
          frames++;
          cameras.submit(_frame(format, rgba, gray, w, h, rotation, mirrored));
          expect(await results.moveNext(), isTrue);
          final List<Barcode> read =
              results.current.barcodes?.barcodes ?? <Barcode>[];
          final bool rgb =
              format == ZxPixelFormat.rgba || format == ZxPixelFormat.bgra;
          final EngineReadResult expected = await BarcodeEngine.shared
              .readPixels(
                rgb
                    ? PixelBuffer(
                        rgba,
                        width: w,
                        height: h,
                        layout: PixelLayout.rgba,
                      )
                    : PixelBuffer(gray, width: w, height: h),
                const EngineReadOptions(),
              );
          expect(
            _describe(read),
            _describe(expected.barcodes),
            reason: '${files[i]} ${format.name} $rotation° $mirrored',
          );
          if (read.isNotEmpty) {
            found++;
          }
        }
        debugPrint('fzx_camera.wasm: $frames frames, $found with codes');
        expect(frames, greaterThan(100));
        expect(found, greaterThan(frames ~/ 3));
        await task.cancel();
        await results.cancel();
      } finally {
        camera.dispose();
        cameras.uninstall();
      }
    });
  });

  testWidgets('reads the frames of the browser camera', (
    WidgetTester tester,
  ) async {
    final ZxCamera camera = ZxCamera(
      const ZxCameraConfig(resolution: ZxCameraResolution.vga),
    );
    addTearDown(camera.dispose);
    final ZxFrameTask<FzxCameraResult> task = addFzxProcessor(camera);
    final List<FzxCameraResult> results = <FzxCameraResult>[];
    final List<Object> errors = <Object>[];
    task.results.listen(results.add, onError: errors.add);
    await camera.open();
    await task.started;
    task.send(fzxCameraSettings(const EngineReadOptions(), samples: true));
    final DateTime deadline = DateTime.now().add(const Duration(seconds: 15));
    while (results.length < 5) {
      if (DateTime.now().isAfter(deadline)) {
        fail('no results: ${camera.stats}, ${task.stats}, $errors');
      }
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(errors, isEmpty);
    final FzxCameraResult last = results.last;
    expect(last.readMicros, isNotNull);
    expect(last.width * last.height, 640 * 480);
    expect(last.window, isNotNull);
    debugPrint('fzx_camera.wasm on the camera: ${task.stats}');
    await task.cancel();
  });
}
