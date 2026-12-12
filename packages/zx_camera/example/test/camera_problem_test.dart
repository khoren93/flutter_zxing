import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zx_camera/testing.dart';
import 'package:zx_camera/zx_camera.dart';
import 'package:zx_camera_example/main.dart';
import 'package:zx_camera_example/src/camera_page.dart';
import 'package:zx_camera_example/src/camera_problem.dart';
import 'package:zx_camera_example/src/hub.dart';

void main() {
  group('CameraProblem.of', () {
    test('an error comes before an interruption', () {
      expect(
        CameraProblem.of(
          const ZxCameraException(ZxCameraErrorCode.failed),
          ZxCameraInterruption.inUse,
        ),
        CameraProblem.failed,
      );
    });

    test('names each error code in words', () {
      CameraProblem? of(ZxCameraErrorCode code) =>
          CameraProblem.of(ZxCameraException(code), null);
      expect(of(ZxCameraErrorCode.permissionDenied), CameraProblem.permission);
      expect(of(ZxCameraErrorCode.notFound), CameraProblem.noCamera);
      expect(of(ZxCameraErrorCode.disconnected), CameraProblem.noCamera);
      expect(of(ZxCameraErrorCode.unsupported), CameraProblem.failed);
      expect(of(ZxCameraErrorCode.failed), CameraProblem.failed);
      expect(of(ZxCameraErrorCode.notOpen), CameraProblem.failed);
    });

    test('knows the camera plugin denied', () {
      expect(
        CameraProblem.of(
          'CameraException(CameraAccessDenied, Camera access denied)',
          null,
        ),
        CameraProblem.permission,
      );
      expect(CameraProblem.of(StateError('?'), null), CameraProblem.failed);
    });

    test('names each interruption, and none out of sight', () {
      CameraProblem? of(ZxCameraInterruption? why) =>
          CameraProblem.of(null, why);
      expect(of(ZxCameraInterruption.disconnected), CameraProblem.unplugged);
      expect(of(ZxCameraInterruption.inUse), CameraProblem.inUse);
      expect(of(ZxCameraInterruption.otherCamera), CameraProblem.inUse);
      expect(of(ZxCameraInterruption.systemPressure), CameraProblem.hot);
      expect(of(ZxCameraInterruption.multitasking), CameraProblem.sharing);
      expect(of(ZxCameraInterruption.background), isNull);
      expect(of(null), isNull);
    });

    test('a button only where the camera does not come back by itself', () {
      expect(
        [
          for (final problem in CameraProblem.values)
            if (!problem.waits) problem,
        ],
        [
          CameraProblem.permission,
          CameraProblem.noCamera,
          CameraProblem.failed,
        ],
      );
    });
  });

  group('the Camera tab without a picture', () {
    late ZxFakeCameras cameras;
    late List<ZxCameraDevice> all;
    setUp(() {
      cameras = ZxFakeCameras()..install();
      all = cameras.devices;
    });
    tearDown(() => cameras.uninstall());

    // The waiting line turns forever: no pumpAndSettle.
    Future<Hub> start(WidgetTester tester) async {
      await tester.pumpWidget(const ExampleApp());
      await tester.pump();
      final hub = HubScope.read(tester.element(find.byType(CameraPage)));
      await settle(tester, hub);
      return hub;
    }

    testWidgets('shows nothing while the camera runs', (tester) async {
      final hub = await start(tester);
      expect(hub.lane, isNotNull);
      expect(find.byType(ProblemCard), findsNothing);
    });

    testWidgets('no access: the settings, and back by itself', (tester) async {
      cameras
        ..permission = ZxCameraPermission.denied
        ..answer = ZxCameraPermission.denied;
      final hub = await start(tester);
      expect(find.text('Camera access is off'), findsOneWidget);
      expect(find.text('Waiting for the camera'), findsNothing);
      expect(find.text('Try again'), findsNothing);

      await tester.tap(find.text('Open the settings'));
      await settle(tester, hub);
      expect(cameras.openedSettings, 1);

      cameras.permission = ZxCameraPermission.granted;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester, hub);
      expect(find.byType(ProblemCard), findsNothing);
      expect(cameras.running, isNotNull);
    });

    testWidgets('unplugged: waits, and the picture comes back', (tester) async {
      final hub = await start(tester);
      cameras.devices = all.where((d) => d.id != cameras.running!.id).toList();
      await settle(tester, hub);
      expect(find.text('The camera was unplugged'), findsOneWidget);
      expect(find.text('Waiting for the camera'), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);

      cameras.devices = all;
      await settle(tester, hub);
      expect(find.byType(ProblemCard), findsNothing);
      expect(cameras.running, isNotNull);
    });

    testWidgets('in use by another app: waits', (tester) async {
      final hub = await start(tester);
      cameras.interrupt(ZxCameraInterruption.inUse);
      await settle(tester, hub);
      expect(find.text('Another app is using the camera'), findsOneWidget);
      expect(find.text('Waiting for the camera'), findsOneWidget);

      cameras.endInterruption();
      await settle(tester, hub);
      expect(find.byType(ProblemCard), findsNothing);
    });

    testWidgets('no camera: tries again', (tester) async {
      cameras.devices = [];
      final hub = await start(tester);
      expect(find.text('No camera found'), findsOneWidget);
      expect(find.text('Details for developers'), findsNothing);

      cameras.devices = all;
      await tester.tap(find.text('Try again'));
      await settle(tester, hub);
      expect(find.byType(ProblemCard), findsNothing);
      expect(cameras.running, isNotNull);
    });

    testWidgets('failed: the details folded, and tries again', (tester) async {
      cameras.openError = const ZxCameraException(
        ZxCameraErrorCode.failed,
        'The driver stopped',
      );
      final hub = await start(tester);
      expect(find.text('The camera could not start'), findsOneWidget);
      expect(find.textContaining('The driver stopped'), findsNothing);

      await tester.tap(find.text('Details for developers'));
      await tester.pump();
      expect(find.textContaining('The driver stopped'), findsOneWidget);

      cameras.openError = null;
      await tester.tap(find.text('Try again'));
      await settle(tester, hub);
      expect(find.byType(ProblemCard), findsNothing);
      expect(cameras.running, isNotNull);
    });
  });

  // Processors and Devices show the card of the showcase camera, above
  // their own controls.
  for (final tab in ['Processors', 'Devices']) {
    group('the $tab tab without a picture', () {
      late ZxFakeCameras cameras;
      late List<ZxCameraDevice> all;
      setUp(() {
        cameras = ZxFakeCameras()..install();
        all = cameras.devices;
      });
      tearDown(() => cameras.uninstall());

      Future<Hub> start(WidgetTester tester) async {
        await tester.pumpWidget(const ExampleApp());
        await tester.pump();
        final hub = HubScope.read(tester.element(find.byType(CameraPage)));
        await settle(tester, hub);
        await tester.tap(find.text(tab));
        await settle(tester, hub);
        return hub;
      }

      // The tabs tick and the waiting line turns: end them before the test.
      Future<void> end(WidgetTester tester, Hub hub) async {
        await tester.pumpWidget(const SizedBox());
        await settle(tester, hub);
      }

      testWidgets('shows nothing while the camera runs', (tester) async {
        final hub = await start(tester);
        expect(hub.showcase.value.status, ZxCameraStatus.running);
        expect(find.byType(ProblemCard), findsNothing);
        await end(tester, hub);
      });

      testWidgets('no access: the settings', (tester) async {
        cameras
          ..permission = ZxCameraPermission.denied
          ..answer = ZxCameraPermission.denied;
        final hub = await start(tester);
        expect(find.text('Camera access is off'), findsOneWidget);
        await tester.tap(find.text('Open the settings'));
        await settle(tester, hub);
        expect(cameras.openedSettings, 1);

        cameras.permission = ZxCameraPermission.granted;
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await settle(tester, hub);
        expect(find.byType(ProblemCard), findsNothing);
        await end(tester, hub);
      });

      testWidgets('in use by another app: waits', (tester) async {
        final hub = await start(tester);
        cameras.interrupt(ZxCameraInterruption.inUse);
        await settle(tester, hub);
        expect(find.text('Another app is using the camera'), findsOneWidget);
        expect(find.text('Waiting for the camera'), findsOneWidget);

        cameras.endInterruption();
        await settle(tester, hub);
        expect(find.byType(ProblemCard), findsNothing);
        await end(tester, hub);
      });

      testWidgets('no camera: tries again', (tester) async {
        cameras.devices = [];
        final hub = await start(tester);
        expect(find.text('No camera found'), findsOneWidget);

        cameras.devices = all;
        await tester.tap(find.text('Try again'));
        await settle(tester, hub);
        expect(find.byType(ProblemCard), findsNothing);
        expect(hub.showcase.value.status, ZxCameraStatus.running);
        await end(tester, hub);
      });

      testWidgets('failed: the details, and tries again', (tester) async {
        cameras.openError = const ZxCameraException(
          ZxCameraErrorCode.failed,
          'The driver stopped',
        );
        final hub = await start(tester);
        expect(find.text('The camera could not start'), findsOneWidget);
        await tester.tap(find.text('Details for developers'));
        await tester.pump();
        expect(find.textContaining('The driver stopped'), findsOneWidget);

        cameras.openError = null;
        await tester.tap(find.text('Try again'));
        await settle(tester, hub);
        expect(find.byType(ProblemCard), findsNothing);
        expect(hub.showcase.value.status, ZxCameraStatus.running);
        await end(tester, hub);
      });
    });
  }
}

/// Lets the hub and the camera finish what they do.
Future<void> settle(WidgetTester tester, Hub hub) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(() => hub.settled);
    await tester.pump(const Duration(milliseconds: 50));
  }
}
