// The scanner on zx_camera: zx_camera's test cameras hand frames to the
// engine's native processor, as a device's camera does, and the controller
// reports what it finds.
@Tags(<String>['native'])
@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/flutter_zxing.dart';
import 'package:flutter_zxing/src/engine/engine.dart';
import 'package:flutter_zxing/src/engine/engine_protocol.dart';
import 'package:flutter_zxing/src/scanning/scanner_controller.dart';
import 'package:zx_camera/testing.dart';
import 'package:zx_camera/zx_camera.dart';

const int _width = 1280, _height = 720;

/// A frame as the back camera sends it, turned 90° into the picture, with
/// QR codes of [codes] whose top left modules are at the points given in
/// the frame, 6 pixels a module.
Future<ZxFrame> _frame([
  Map<String, Offset> codes = const <String, Offset>{},
]) async {
  final Uint8List gray = Uint8List(_width * _height)
    ..fillRange(0, _width * _height, 255);
  for (final MapEntry<String, Offset> code in codes.entries) {
    final EngineSymbol qr = await BarcodeEngine.shared.write(
      utf8.encode(code.key),
      binary: false,
      format: 'QRCode',
      options: '',
    );
    final int left = code.value.dx.toInt(), top = code.value.dy.toInt();
    for (int y = 0; y < qr.height * 6; y++) {
      for (int x = 0; x < qr.width * 6; x++) {
        if (qr.modules[(y ~/ 6) * qr.width + x ~/ 6] != 0) {
          gray[(top + y) * _width + left + x] = 0;
        }
      }
    }
  }
  return ZxFrame(
    format: ZxPixelFormat.gray,
    geometry: const ZxFrameGeometry(
      width: _width,
      height: _height,
      rotation: 90,
    ),
    planes: <ZxPlane>[
      ZxPlane(bytes: gray, width: _width, height: _height, bytesPerRow: _width),
    ],
  );
}

/// The middle of the frame: in the scan window.
const Offset _middle = Offset(560, 280);

Future<void> _until(bool Function() test, [String? what]) async {
  final DateTime end = DateTime.now().add(const Duration(seconds: 5));
  while (!test()) {
    if (DateTime.now().isAfter(end)) {
      fail('waited in vain${what == null ? '' : ' for $what'}');
    }
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ZxFakeCameras cameras;
  late ScannerController controller;
  late List<BarcodeCapture> captures;
  setUp(() {
    ScannerControllerDebug.cameraFactory = null;
    cameras = ZxFakeCameras()..install();
    captures = <BarcodeCapture>[];
  });
  tearDown(() {
    controller.dispose();
    cameras.uninstall();
  });

  Future<void> open({
    DetectionMode detection = DetectionMode.continuous,
    Set<BarcodeFormat>? formats,
  }) async {
    controller = ScannerController(
      detection: detection,
      formats: formats,
      autoStart: false,
    );
    controller.barcodes.listen(captures.add);
    await controller.start();
    expect(controller.value.status, ScannerStatus.running);
    await _until(() => cameras.makesFrames, 'frames wanted');
  }

  /// Submits [frame] and waits for the processor to take it.
  Future<void> submit(ZxFrame frame) async {
    cameras.submit(frame);
    // Results come only with finds: a moment for one that does not.
    await Future<void>.delayed(const Duration(milliseconds: 60));
  }

  test('opens zx_camera with what the device can do', () async {
    await open();
    final ScannerState state = controller.value;
    expect(state.torch, TorchState.off);
    expect(state.minZoom, 0.5);
    expect(state.maxZoom, 10);
    expect(state.facing, CameraFacing.back);
    expect(state.canSwitchCamera, isTrue);
    expect(state.previewSize, const Size(720, 1280));
    expect(state.camera?.id, 'back');
  });

  test('reports a code with its place in the picture and its cut', () async {
    await open();
    await submit(await _frame(<String, Offset>{'here': _middle}));
    await _until(() => captures.isNotEmpty, 'a capture');
    final BarcodeCapture capture = captures.single;
    expect(capture.barcode.text, 'here');
    expect(capture.imageSize, const Size(720, 1280));
    // Turned by 90°: the frame's x is the picture's y.
    final Rect bounds = capture.barcode.position.bounds;
    expect(bounds.top, closeTo(_middle.dx, 8));
    expect(bounds.right, closeTo(_height - _middle.dy, 8));
    expect(await capture.snapshot(), isNotNull);
  });

  test('continuous reports every frame, a pause none', () async {
    await open();
    final ZxFrame code = await _frame(<String, Offset>{'again': _middle});
    await submit(code);
    await submit(code);
    await _until(() => captures.length == 2, 'two captures');
    await controller.pause();
    await submit(code);
    await submit(code);
    expect(captures, hasLength(2));
    await controller.resume();
    await _until(() => cameras.makesFrames);
    await submit(code);
    await _until(() => captures.length == 3, 'a third capture');
  });

  test('once: one find, then paused until resumed', () async {
    await open(detection: DetectionMode.once);
    final ZxFrame code = await _frame(<String, Offset>{'once': _middle});
    await submit(code);
    await _until(() => captures.isNotEmpty);
    await submit(code);
    await submit(code);
    expect(captures, hasLength(1));
    expect(controller.value.status, ScannerStatus.paused);
    // Its frame, kept from the find.
    final ui.Image? image = await controller.lastFrameImage();
    expect(image, isNotNull);
    expect((image!.width, image.height), (720, 1280));
    image.dispose();
    await controller.resume();
    await _until(() => cameras.makesFrames);
    await submit(code);
    await _until(() => captures.length == 2, 'a find after the resume');
  });

  test('distinct: a code is reported again after repeatAfter', () async {
    await open(detection: DetectionMode.distinct);
    controller.repeatAfter = Duration.zero;
    final ZxFrame code = await _frame(<String, Offset>{'distinct': _middle});
    await submit(code);
    await _until(() => captures.isNotEmpty);
    expect(captures, hasLength(1));
  });

  test('reads only the formats and the window asked for', () async {
    await open(formats: <BarcodeFormat>{BarcodeFormat.dataMatrix});
    final ZxFrame code = await _frame(<String, Offset>{'qr': _middle});
    await submit(code);
    expect(captures, isEmpty);
    controller.formats = <BarcodeFormat>{BarcodeFormat.qrCode};
    await submit(code);
    await _until(() => captures.isNotEmpty, 'the code once QR is asked for');

    // A code at the edge of the frame, outside the centered window.
    captures.clear();
    await submit(await _frame(<String, Offset>{'edge': const Offset(10, 10)}));
    expect(captures, isEmpty);
    controller.scanWindow = const ScanWindow.full();
    await submit(await _frame(<String, Offset>{'edge': const Offset(10, 10)}));
    await _until(() => captures.isNotEmpty, 'the code in the whole window');
  });

  test('the samples of the diagnostics come for every frame', () async {
    await open();
    final List<ScannerFrameSample> samples = <ScannerFrameSample>[];
    final StreamSubscription<ScannerFrameSample> listening = controller
        .frameSamples
        .listen(samples.add);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    final ZxFrame blank = await _frame();
    await submit(blank);
    await submit(blank);
    await _until(() => samples.length >= 2, 'samples');
    expect(samples.first.found, isFalse);
    expect(samples.first.frameSize, const Size(1280, 720));
    expect(samples.first.crop, isNotNull);
    await listening.cancel();
  });

  test('frames to record: the part read, with what was read', () async {
    await open();
    final List<ScannerFrameSample> samples = <ScannerFrameSample>[];
    final StreamSubscription<ScannerFrameSample> listening = controller
        .frameSamples
        .listen(samples.add);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await submit(await _frame());
    await _until(() => samples.isNotEmpty, 'a sample');
    // Not asked for: no pixels.
    expect(controller.lastFrame, isNull);

    controller.recordPixels = true;
    await Future<void>.delayed(const Duration(milliseconds: 20));
    samples.clear();
    await submit(await _frame(<String, Offset>{'kept': _middle}));
    await _until(
      () => samples.any((ScannerFrameSample s) => s.found),
      'the code',
    );
    final (PixelBuffer pixels, Rect? crop) = controller.lastFrame!;
    // The part read, as large as the sample's crop, and nothing outside.
    expect(crop, isNull);
    final Rect read = samples
        .lastWhere((ScannerFrameSample s) => s.found)
        .crop!;
    expect(pixels.width, read.width);
    expect(pixels.height, read.height);
    expect(pixels.bytes.length, pixels.width * pixels.height);
    // It reads as the frame did.
    final Barcode? again = await const BarcodeReader().readPixels(pixels);
    expect(again?.text, 'kept');
    await listening.cancel();
  });

  test('the next frame in color while it runs', () async {
    await open();
    final Future<ui.Image?> image = controller.lastFrameImage();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await submit(await _frame());
    final ui.Image? next = await image;
    expect(next, isNotNull);
    next!.dispose();
  });

  test('torch, zoom and focus reach the camera', () async {
    await open();
    await controller.setTorch(true);
    expect(cameras.torch, isTrue);
    expect(controller.value.torch, TorchState.on);
    await controller.setZoom(3);
    expect(cameras.zoom, 3);
    expect(controller.value.zoom, 3);
    await controller.setFocusPoint(const Offset(0.25, 0.75));
    // The fake camera keeps it in the frame's terms: turned by 90°.
    expect(cameras.focus, const Offset(0.75, 0.75));
    expect(controller.value.focusLocked, isFalse);
  });

  test('the lenses of the camera, for the zoom buttons', () async {
    await open();
    expect(controller.value.lensZooms, <double>[0.5, 1, 3]);
    expect(controller.value.minZoom, 0.5);
    expect(controller.value.maxZoom, 10);
  });

  test('a lock of focus holds until reset, and ends with the camera', () async {
    await open();
    await controller.setFocusPoint(const Offset(0.5, 0.5), lock: true);
    expect(cameras.focusLocked, isTrue);
    expect(controller.value.focusLocked, isTrue);
    await controller.resetFocus();
    expect(cameras.focusLocked, isFalse);
    expect(controller.value.focusLocked, isFalse);

    await controller.setFocusPoint(const Offset(0.5, 0.5), lock: true);
    expect(controller.value.focusLocked, isTrue);
    // A tap focuses again without the lock.
    await controller.setFocusPoint(const Offset(0.3, 0.3));
    expect(controller.value.focusLocked, isFalse);

    await controller.setFocusPoint(const Offset(0.5, 0.5), lock: true);
    await controller.switchCamera();
    expect(controller.value.facing, CameraFacing.front);
    expect(controller.value.focusLocked, isFalse);
    // The front camera cannot hold focus.
    await controller.setFocusPoint(const Offset(0.5, 0.5), lock: true);
    expect(controller.value.focusLocked, isFalse);
  });

  test('lists the cameras and opens the one chosen', () async {
    final List<ScannerCamera> all = await ScannerController.availableCameras();
    expect(all.map((ScannerCamera c) => c.id), <String>['back', 'front']);
    await open();
    await controller.selectCamera(all.last);
    expect(controller.value.status, ScannerStatus.running);
    expect(controller.value.facing, CameraFacing.front);
    expect(cameras.running?.id, 'front');
    expect(controller.value.mirrored, isTrue);
  });

  testWidgets('shows the preview, and the outlines fade with the codes', (
    WidgetTester tester,
  ) async {
    controller = ScannerController();
    final List<int> shown = <int>[];
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: BarcodeScanner(
          controller: controller,
          overlayBuilder: (BuildContext context, ScannerLayout layout) {
            shown.add(layout.barcodes.length);
            return const SizedBox.expand();
          },
        ),
      ),
    );
    Future<void> settle(bool Function() test) async {
      for (int i = 0; i < 200 && !test(); i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
      expect(test(), isTrue);
    }

    await settle(() => controller.value.status == ScannerStatus.running);
    await settle(() => cameras.makesFrames);
    final ZxFrame code = (await tester.runAsync(
      () => _frame(<String, Offset>{'outlined': _middle}),
    ))!;
    cameras.submit(code);
    await settle(() => shown.isNotEmpty && shown.last == 1);
    // The preview's shape comes with the first frame.
    expect(find.byType(ZxCameraPreview), findsOneWidget);
    // The code is gone: one empty result, then nothing; the outline fades.
    cameras.submit((await tester.runAsync(_frame))!);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 700)),
    );
    await settle(() => shown.last == 0);
    await tester.pumpWidget(const SizedBox());
  });

  test('a camera that fails is an error of the scanner', () async {
    await open();
    cameras.fail(const ZxCameraException(ZxCameraErrorCode.failed));
    await _until(() => controller.value.status == ScannerStatus.error);
    expect(controller.value.error, isA<CameraFailureException>());
  });

  test('without permission the scanner says so', () async {
    cameras
      ..permission = ZxCameraPermission.denied
      ..answer = ZxCameraPermission.denied;
    controller = ScannerController(autoStart: false);
    await controller.start();
    expect(controller.value.status, ScannerStatus.error);
    expect(controller.value.error, isA<CameraPermissionException>());
  });
}
