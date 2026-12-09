import 'package:flutter_test/flutter_test.dart';
import 'package:zx_camera/src/camera/camera.dart';
import 'package:zx_camera/src/platform/camera_platform.dart';
import 'package:zx_camera/testing.dart';
import 'package:zx_camera/zx_camera.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ZxFakeCameras cameras;
  late ZxCamera camera;
  setUp(() {
    cameras = ZxFakeCameras()..install();
    camera = ZxCamera();
  });
  tearDown(() {
    camera.dispose();
    cameras.uninstall();
  });

  Matcher throwsCamera(ZxCameraErrorCode code) => throwsA(
    isA<ZxCameraException>().having((error) => error.code, 'code', code),
  );

  ZxCameraConfig select(ZxCameraSelector selector) =>
      ZxCameraConfig(selector: selector);

  test('takes the place of the device', () async {
    expect(ZxCamera.isSupported, isTrue);
    expect(await ZxCamera.devices(), ZxFakeCameras.defaultDevices);
    final installed = CameraPlatform.instance;
    cameras.uninstall();
    expect(CameraPlatform.instance, isNot(installed));
  });

  test('opens the camera asked for', () async {
    await camera.open();
    expect(cameras.running!.id, 'back');
    await camera.configure(select(ZxCameraSelector.front));
    expect(cameras.running!.id, 'front');
    expect(camera.value.geometry!.mirrored, isTrue);
    await camera.configure(select(const ZxCameraSelector.device('back')));
    expect(cameras.running!.id, 'back');
    // There is none that looks there: the first one.
    await camera.configure(
      select(const ZxCameraSelector.facing(ZxCameraFacing.external)),
    );
    expect(cameras.running!.id, 'back');
    await expectLater(
      camera.configure(select(const ZxCameraSelector.device('none'))),
      throwsCamera(ZxCameraErrorCode.notFound),
    );
    expect(cameras.running, isNull);
  });

  test('a device without cameras', () async {
    cameras.devices = const [];
    await expectLater(camera.open(), throwsCamera(ZxCameraErrorCode.notFound));
  });

  test('the first camera of several', () async {
    cameras.devices = const [
      ZxCameraDevice(id: 'a', name: 'a', facing: ZxCameraFacing.back),
      ZxCameraDevice(id: 'b', name: 'b', facing: ZxCameraFacing.back),
    ];
    await camera.open();
    expect(cameras.running!.id, 'a');
  });

  test('cameras come and go', () async {
    final change = ZxCamera.deviceChanges.first;
    cameras.devices = const [];
    expect(await change, isEmpty);
    expect(await ZxCamera.devices(), isEmpty);
  });

  test('an open camera that is unplugged comes back with it', () async {
    final all = cameras.devices;
    await camera.open();
    cameras.devices = [all.last];
    await pumpEventQueue();
    expect(camera.value.interruption, ZxCameraInterruption.disconnected);
    expect(cameras.running, isNull);
    cameras.devices = all;
    await pumpEventQueue();
    expect(camera.value.isRunning, isTrue);
    expect(cameras.running!.id, all.first.id);
  });

  test('has the geometry of the config', () async {
    await camera.configure(
      const ZxCameraConfig(
        resolution: ZxCameraResolution.hd,
        mirror: ZxMirror.always,
        preview: false,
      ),
    );
    await camera.open();
    const geometry = ZxFrameGeometry(
      width: 1280,
      height: 720,
      rotation: 90,
      mirrored: true,
    );
    expect(camera.value.geometry, geometry);
    expect(cameraView(camera).value, const CameraView(geometry));
    cameras.rotate(0);
    expect(camera.value.geometry!.rotation, 0);
    await camera.configure(const ZxCameraConfig(mirror: ZxMirror.never));
    expect(camera.value.geometry!.mirrored, isFalse);
    expect(cameraView(camera).value!.texture, isNotNull);
  });

  test('is turned while it is paused', () async {
    await camera.open();
    await camera.pause();
    cameras.rotate(180);
    await camera.resume();
    expect(camera.value.geometry!.rotation, 180);
  });

  test('asks the user', () async {
    cameras
      ..permission = ZxCameraPermission.denied
      ..answer = ZxCameraPermission.blocked;
    await expectLater(
      camera.open(),
      throwsCamera(ZxCameraErrorCode.permissionDenied),
    );
    expect(cameras.permissionRequests, 1);
    await ZxCamera.openSettings();
    expect(cameras.openedSettings, 1);
    cameras.permission = ZxCameraPermission.granted;
    await camera.open();
    expect(cameras.permissionRequests, 1);
    expect(await ZxCamera.checkPermission(), ZxCameraPermission.granted);
  });

  test('fails', () async {
    const error = ZxCameraException(ZxCameraErrorCode.failed, 'why');
    cameras.openError = error;
    await expectLater(camera.open(), throwsA(error));
    cameras
      ..openError = null
      ..startError = error;
    await expectLater(camera.open(), throwsA(error));
    cameras.startError = null;
    await camera.open();
    cameras.fail(error);
    expect(camera.value.error, error);
    await pumpEventQueue();
    expect(cameras.running, isNull);
    // Nothing to fail.
    cameras
      ..fail(error)
      ..interrupt(ZxCameraInterruption.inUse)
      ..endInterruption()
      ..turnTorchOff()
      ..rotate(180);
  });

  test('is interrupted', () async {
    await camera.open();
    cameras.interrupt(ZxCameraInterruption.systemPressure);
    expect(camera.value.interruption, ZxCameraInterruption.systemPressure);
    expect(cameras.running, isNotNull);
    cameras.endInterruption();
    expect(camera.value.isRunning, isTrue);
  });

  // There are no tasks on the web.
  test('makes frames only while a task wants them', testOn: 'vm', () async {
    await camera.open();
    expect(cameras.makesFrames, isFalse);
    final task = camera.process((frame) => frame.width);
    expect(cameras.makesFrames, isTrue);
    task.enabled = false;
    expect(cameras.makesFrames, isFalse);
    task.enabled = true;
    final images = camera.images(format: ZxPixelFormat.gray).listen((_) {});
    await task.cancel();
    expect(cameras.makesFrames, isTrue);
    // A stream that is paused may go on in a moment.
    images.pause();
    expect(cameras.makesFrames, isTrue);
    images.resume();
    expect(cameras.makesFrames, isTrue);
    await images.cancel();
    expect(cameras.makesFrames, isFalse);
  });

  test('has controls', () async {
    expect(cameras.zoom, isNull);
    expect(cameras.torch, isFalse);
    await camera.open();
    expect(cameras.zoom, 1);
    await camera.setZoom(2);
    await camera.setTorch(true);
    await camera.setExposureOffset(-1);
    await camera.focusAt(const Offset(0.25, 0.5));
    expect(cameras.zoom, 2);
    expect(cameras.torch, isTrue);
    expect(cameras.exposureOffset, -1);
    expect(cameras.focus, const Offset(0.5, 0.75));
    expect(cameras.focusLocked, isFalse);
    await camera.focusAt(const Offset(0.25, 0.5), lock: true);
    expect(cameras.focusLocked, isTrue);
    await camera.pause();
    await camera.resume();
    expect(
      (cameras.focus, cameras.focusLocked),
      (const Offset(0.5, 0.75), true),
    );
    await camera.resetFocus();
    expect(cameras.focus, isNull);
    expect(cameras.focusLocked, isFalse);
    cameras.turnTorchOff();
    expect(camera.value.torch, isFalse);
    expect(cameras.torch, isFalse);
    expect(cameras.zoom, 2);
  });
}
