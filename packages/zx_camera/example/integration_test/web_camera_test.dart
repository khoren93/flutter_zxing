// The camera of a browser. Runs in Chrome with its fake camera:
//
//   make camera-web-test
@TestOn('browser')
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:zx_camera/zx_camera.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<ZxCameraState> until(
    WidgetTester tester,
    ZxCamera camera,
    bool Function(ZxCameraState state) test,
  ) async {
    final deadline = DateTime.now().add(const Duration(seconds: 10));
    while (!test(camera.value)) {
      if (DateTime.now().isAfter(deadline)) {
        fail('waited in vain, at ${camera.value}');
      }
      await tester.pump(const Duration(milliseconds: 50));
    }
    return camera.value;
  }

  testWidgets('the browser has a camera', (tester) async {
    expect(ZxCamera.isSupported, isTrue);
    expect(await ZxCamera.requestPermission(), ZxCameraPermission.granted);
    expect(await ZxCamera.checkPermission(), ZxCameraPermission.granted);
    final devices = await ZxCamera.devices();
    expect(devices, isNotEmpty);
    expect(devices.first.id, isNotEmpty);
  });

  testWidgets('a camera opens, shows its picture and closes', (tester) async {
    final camera = ZxCamera(
      const ZxCameraConfig(resolution: ZxCameraResolution.vga),
    );
    addTearDown(camera.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ZxCameraPreview(camera),
      ),
    );
    await camera.open();
    final state = await until(tester, camera, (state) => state.isRunning);
    expect(state.geometry?.width, 640);
    expect(state.geometry?.height, 480);
    expect(state.device?.id, isNotEmpty);
    await tester.pump();
    expect(find.byType(HtmlElementView), findsOneWidget);

    await camera.pause();
    await until(tester, camera, (s) => s.status == ZxCameraStatus.paused);
    await camera.resume();
    await until(tester, camera, (state) => state.isRunning);

    // The fake camera has no torch.
    await expectLater(
      camera.setTorch(true),
      throwsA(isA<ZxCameraException>()),
    );

    await camera.close();
    await until(tester, camera, (s) => s.status == ZxCameraStatus.closed);
    await tester.pump();
    expect(find.byType(HtmlElementView), findsNothing);
  });

  testWidgets('a camera that is not there is not found', (tester) async {
    final camera = ZxCamera(
      const ZxCameraConfig(selector: ZxCameraSelector.device('nowhere')),
    );
    addTearDown(camera.dispose);
    await expectLater(
      camera.open(),
      throwsA(
        isA<ZxCameraException>().having(
          (error) => error.code,
          'code',
          ZxCameraErrorCode.notFound,
        ),
      ),
    );
    expect(camera.value.status, ZxCameraStatus.failed);
  });
}
