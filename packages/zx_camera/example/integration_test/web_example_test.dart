// The example in a browser: the comparison with camera_web, the pixel work in
// Dart, and the app. Runs in Chrome and Firefox with their fake cameras:
//
//   make camera-web-test
@TestOn('browser')
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:zx_camera/zx_camera.dart';
import 'package:zx_camera_example/main.dart';
import 'package:zx_camera_example/src/brightness.dart';
import 'package:zx_camera_example/src/lanes.dart';
import 'package:zx_camera_example/src/works.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> until(
    WidgetTester tester,
    bool Function() test,
    String what,
  ) async {
    final deadline = DateTime.now().add(const Duration(seconds: 15));
    while (!test()) {
      if (DateTime.now().isAfter(deadline)) fail('waited in vain for $what');
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('the web runs the pixel work alone, in Dart', (tester) async {
    expect(Side.available, [Side.zx, Side.plugin]);
    expect(WorkGroup.here, [WorkGroup.pixel]);
    expect(WorkGroup.pixel.works, isNot(contains(Work.opencv)));
    expect(Work.edges.description, contains('in Dart'));
  });

  for (final (side, work) in [
    for (final side in Side.available)
      for (final work in [Work.brightness, Work.edges, Work.blur, Work.rgba])
        (side, work),
  ]) {
    testWidgets('${side.label} does ${work.label} on its frames', (
      tester,
    ) async {
      final lane = side.lane(
        work,
        const ZxCameraConfig(resolution: ZxCameraResolution.vga),
      );
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Builder(builder: lane.preview),
        ),
      );
      await lane.open();
      await until(
        tester,
        () => lane.done >= 10 || lane.error.value != null,
        '10 frames',
      );
      expect(lane.error.value, isNull);
      expect(lane.result, isNotNull);
      expect(lane.result, inInclusiveRange(0, 1));
      // camera takes the nearest of its presets, which the browser may not
      // give as it is.
      final facts = lane.facts!;
      debugPrint('${side.label}: $facts');
      expect(facts.width, side == Side.zx ? 640 : greaterThan(0));
      expect(facts.height, side == Side.zx ? 480 : greaterThan(0));
      await until(
        tester,
        () => lane.workTime > Duration.zero,
        'the time of the work',
      );
      await lane.close();
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('the brightness of Processors runs its C in WebAssembly', (
    tester,
  ) async {
    expect(brightnessDetail, contains('WebAssembly'));
    final camera = ZxCamera(
      const ZxCameraConfig(resolution: ZxCameraResolution.vga),
    );
    addTearDown(camera.dispose);
    final task = addBrightness(camera);
    final levels = <double>[];
    task.results.listen(levels.add);
    await camera.open();
    await until(tester, () => levels.length >= 3, '3 results');
    expect(levels, everyElement(inInclusiveRange(0, 1)));
    await task.cancel();
  });

  testWidgets('the app opens with the camera of zx_camera', (tester) async {
    await tester.pumpWidget(const ExampleApp());
    await until(
      tester,
      () => find.byType(HtmlElementView).evaluate().isNotEmpty,
      'the preview',
    );
    expect(find.text('Main thread'), findsOneWidget);
    expect(find.text('Faces'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 500));
  });
}
