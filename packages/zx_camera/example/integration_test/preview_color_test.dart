// The colors of the preview against those of the frames, as the core makes
// them: the preview is drawn by Flutter, which takes every YUV texture for
// BT.601, while cameras label large frames BT.709.
//
//   flutter test integration_test/preview_color_test.dart -d <device>
//
// With the camera on something of one strong color that fills the middle of
// the picture: the matrices differ little on gray.
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:camera/camera.dart' as plugin;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:zx_camera/zx_camera.dart';

typedef _Rgb = (double, double, double);

_Rgb _mean(Uint8List rgba, int width, Rect box) {
  var (r, g, b, n) = (0, 0, 0, 0);
  for (var y = box.top.toInt(); y < box.bottom.toInt(); y++) {
    for (var x = box.left.toInt(); x < box.right.toInt(); x++) {
      final i = (y * width + x) * 4;
      r += rgba[i];
      g += rgba[i + 1];
      b += rgba[i + 2];
      n++;
    }
  }
  return (r / n, g / n, b / n);
}

String _show(_Rgb c) =>
    '(${c.$1.toStringAsFixed(1)}, ${c.$2.toStringAsFixed(1)}, '
    '${c.$3.toStringAsFixed(1)})';

/// The mean color of the middle of the screen.
Future<_Rgb> _screenMiddle(
  WidgetTester tester,
  IntegrationTestWidgetsFlutterBinding binding,
  String name,
) async {
  final shot = (await tester.runAsync(() => binding.takeScreenshot(name)))!;
  final pixels = (await tester.runAsync(() async {
    final codec = await ui.instantiateImageCodec(Uint8List.fromList(shot));
    final picture = (await codec.getNextFrame()).image;
    final bytes = await picture.toByteData();
    return (picture.width, picture.height, bytes!.buffer.asUint8List());
  }))!;
  final (width, height, rgba) = pixels;
  final side = width * 0.06;
  return _mean(
    rgba,
    width,
    Rect.fromCenter(
      center: Offset(width / 2, height / 2),
      width: side,
      height: side,
    ),
  );
}

Future<void> _showFor(WidgetTester tester, int milliseconds) async {
  for (var i = 0; i < milliseconds ~/ 50; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // The camera plugin, for comparison: its preview is of the frames of its
  // image stream, in the format asked for.
  for (final format in const [
    plugin.ImageFormatGroup.bgra8888,
    plugin.ImageFormatGroup.yuv420,
  ]) {
    testWidgets('the camera plugin, ${format.name}', (tester) async {
      final cameras = (await tester.runAsync(plugin.availableCameras))!;
      final controller = plugin.CameraController(
        cameras.firstWhere(
          (c) => c.lensDirection == plugin.CameraLensDirection.back,
        ),
        plugin.ResolutionPreset.veryHigh,
        enableAudio: false,
        imageFormatGroup: format,
      );
      addTearDown(() => tester.runAsync(controller.dispose));
      await tester.runAsync(controller.initialize);
      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox.expand(
            child: FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: controller.value.previewSize!.height,
                height: controller.value.previewSize!.width,
                child: plugin.CameraPreview(controller),
              ),
            ),
          ),
        ),
      );
      await _showFor(tester, 3000);
      final screen = await _screenMiddle(
        tester,
        binding,
        'plugin-${format.name}',
      );
      debugPrint(
        'camera plugin ${controller.value.previewSize} ${format.name}: '
        'screen ${_show(screen)}',
      );
    });
  }

  for (final (resolution, match) in const [
    (ZxCameraResolution.vga, true),
    (ZxCameraResolution.fullHd, true),
    // What it saves: on an iPhone saturated colors look dull.
    (ZxCameraResolution.fullHd, false),
  ]) {
    testWidgets('the preview shows the colors of the frames, $resolution, '
        'matchPreviewColors: $match', (tester) async {
      final camera = ZxCamera(
        ZxCameraConfig(resolution: resolution, matchPreviewColors: match),
      );
      addTearDown(() async {
        await tester.runAsync(camera.close);
        camera.dispose();
      });
      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox.expand(
            child: ZxCameraPreview(camera, fit: BoxFit.cover),
          ),
        ),
      );
      await tester.runAsync(camera.open);
      for (var i = 0; i < 60; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
      }
      final image = (await tester.runAsync(
        () => camera
            .images(
              crop: Rect.fromCenter(
                center: const Offset(0.5, 0.5),
                width: 0.06,
                height: 0.06,
              ),
              width: 16,
              height: 16,
            )
            .first,
      ))!;
      final shot = (await tester.runAsync(
        () => binding.takeScreenshot('preview-${resolution.height}'),
      ))!;
      final pixels = (await tester.runAsync(() async {
        final codec = await ui.instantiateImageCodec(Uint8List.fromList(shot));
        final picture = (await codec.getNextFrame()).image;
        final bytes = await picture.toByteData();
        return (picture.width, picture.height, bytes!.buffer.asUint8List());
      }))!;
      final (width, height, rgba) = pixels;
      final side = width * 0.06;
      final screen = _mean(
        rgba,
        width,
        Rect.fromCenter(
          center: Offset(width / 2, height / 2),
          width: side,
          height: side,
        ),
      );
      final frame = _mean(image.bytes, 16, const Rect.fromLTWH(0, 0, 16, 16));
      final frames = await tester.runAsync(
        () => camera.process((frame) => frame.colorMatrix).results.first,
      );
      final difference = [
        (screen.$1 - frame.$1).abs(),
        (screen.$2 - frame.$2).abs(),
        (screen.$3 - frame.$3).abs(),
      ].reduce((a, b) => a > b ? a : b);
      debugPrint(
        '$resolution, match $match, frames ${frames!.name}: screen ${_show(screen)}, '
        'frame ${_show(frame)}, most apart $difference',
      );
      if (match) {
        expect(difference, lessThan(8));
      }
    });
  }
}
