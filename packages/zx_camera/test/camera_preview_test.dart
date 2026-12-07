import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zx_camera/src/platform/camera_platform.dart';
import 'package:zx_camera/zx_camera.dart';

import 'support/scripted_platform.dart';

/// The picture: a texture, and on the web a `<video>` in a platform view.
final _picture = find.byType(kIsWeb ? HtmlElementView : Texture);

/// The texture or the camera the picture shows.
int _shown(WidgetTester tester) => kIsWeb
    ? tester.widget<HtmlElementView>(_picture).creationParams! as int
    : tester.widget<Texture>(_picture).textureId;

void main() {
  late ScriptedPlatform platform;
  late ZxCamera camera;

  setUp(() {
    CameraPlatform.replacement = platform = ScriptedPlatform();
    camera = ZxCamera();
  });
  tearDown(() {
    camera.dispose();
    CameraPlatform.replacement = null;
  });

  /// In a view of 800 x 600.
  Future<void> show(WidgetTester tester, Widget preview) => tester.pumpWidget(
    Directionality(textDirection: TextDirection.ltr, child: preview),
  );

  Future<void> open(WidgetTester tester) async {
    await camera.open();
    await tester.pump();
  }

  /// Where the picture is, upright: on the web the platform view, which the
  /// browser shows upright.
  Rect pictureRect(WidgetTester tester) =>
      tester.getRect(kIsWeb ? _picture : find.byType(RotatedBox));

  /// Where a corner of the texture is on the screen.
  Offset cornerOf(WidgetTester tester, Alignment corner) {
    final box = tester.renderObject<RenderBox>(_picture);
    return box.localToGlobal(corner.alongSize(box.size));
  }

  testWidgets('shows the picture', (tester) async {
    await show(tester, ZxCameraPreview(camera));
    expect(_picture, findsNothing);

    await open(tester);
    expect(_shown(tester), 7);
    // Upright it is 1080 x 1920.
    const height = 800 * 16 / 9;
    expect(
      pictureRect(tester),
      within(
        distance: 1e-6,
        from: const Rect.fromLTWH(0, (600 - height) / 2, 800, height),
      ),
    );
    expect(
      tester.getRect(find.byType(ClipRect)),
      Offset.zero & const Size(800, 600),
    );
  });

  testWidgets('shows all of the picture', (tester) async {
    await show(
      tester,
      ZxCameraPreview(
        camera,
        fit: BoxFit.contain,
        alignment: Alignment.centerRight,
      ),
    );
    await open(tester);
    const width = 600 * 9 / 16;
    expect(
      pictureRect(tester),
      within(
        distance: 1e-6,
        from: const Rect.fromLTWH(800 - width, 0, width, 600),
      ),
    );
  });

  testWidgets(
    'turns the texture, then mirrors it',
    (tester) async {
      await show(tester, ZxCameraPreview(camera, fit: BoxFit.fill));
      await open(tester);
      const corners = [
        Offset.zero,
        Offset(800, 0),
        Offset(800, 600),
        Offset(0, 600),
      ];
      for (final rotation in [0, 90, 180, 270]) {
        for (final mirrored in [false, true]) {
          platform.running!.listener.onView(
            CameraView(
              geometry,
              PreviewTexture(7, rotation: rotation, mirrored: mirrored),
            ),
          );
          await tester.pump();
          final corner = corners[rotation ~/ 90];
          expect(
            cornerOf(tester, Alignment.topLeft),
            within(
              distance: 1e-6,
              from: mirrored ? Offset(800 - corner.dx, corner.dy) : corner,
            ),
            reason: '$rotation, $mirrored',
          );
        }
      }
    },
    // The browser turns the picture of a camera itself: the preview has
    // nothing to turn, and mirrors the element with CSS.
    skip: kIsWeb,
  );

  testWidgets('has a place for what is under it', (tester) async {
    const placeholder = Text('off');
    await show(tester, ZxCameraPreview(camera, placeholder: placeholder));
    expect(find.text('off'), findsOneWidget);
    await open(tester);
    expect(find.text('off'), findsNothing);
    platform.running!.listener.onInterruption(ZxCameraInterruption.inUse);
    await tester.pump();
    expect(find.text('off'), findsOneWidget);
    expect(_picture, findsNothing);
    platform.running!.listener.onInterruption(null);
    await tester.pump();
    expect(_picture, findsOneWidget);
    await camera.close();
    await tester.pump();
    expect(find.text('off'), findsOneWidget);
  });

  testWidgets('keeps the picture of a paused camera', (tester) async {
    await show(tester, ZxCameraPreview(camera));
    await open(tester);
    await camera.pause();
    await tester.pump();
    expect(_picture, findsOneWidget);
  });

  testWidgets('has an overlay that knows where the picture is', (tester) async {
    final layouts = <ZxPreviewLayout>[];
    await show(
      tester,
      ZxCameraPreview(
        camera,
        overlayBuilder: (context, layout) {
          layouts.add(layout);
          return const Text('overlay');
        },
      ),
    );
    expect(find.text('overlay'), findsNothing);
    await open(tester);
    expect(find.text('overlay'), findsOneWidget);
    expect(layouts.last.pictureRect.size.aspectRatio, closeTo(9 / 16, 1e-9));

    // Built again only when the view changes.
    final built = layouts.length;
    await camera.setZoom(2);
    await camera.setTorch(true);
    await tester.pump();
    expect(layouts, hasLength(built));

    platform.running!.listener.onInterruption(ZxCameraInterruption.inUse);
    await tester.pump();
    expect(find.text('overlay'), findsOneWidget);
    platform.running!.listener.onView(
      const CameraView(ZxFrameGeometry(width: 1920, height: 1080)),
    );
    await tester.pump();
    expect(layouts.last.pictureRect.size.aspectRatio, closeTo(16 / 9, 1e-9));
  });

  testWidgets('tells the layout when it is known, and when it changes', (
    tester,
  ) async {
    final told = <ZxPreviewLayout>[];
    await show(tester, ZxCameraPreview(camera, onLayout: told.add));
    expect(told, isEmpty);
    await open(tester);
    expect(told, hasLength(1));
    expect(told.last.viewSize, const Size(800, 600));
    expect(told.last.pictureRect.size.aspectRatio, closeTo(9 / 16, 1e-9));

    // Not again for the same one.
    await camera.setZoom(2);
    await tester.pump();
    await show(tester, ZxCameraPreview(camera, onLayout: told.add));
    await tester.pump();
    expect(told, hasLength(1));

    platform.running!.listener.onView(
      const CameraView(ZxFrameGeometry(width: 1920, height: 1080)),
    );
    await tester.pump();
    expect(told, hasLength(2));
    expect(told.last.pictureRect.size.aspectRatio, closeTo(16 / 9, 1e-9));

    // Another camera has its own.
    final other = ZxCamera();
    addTearDown(other.dispose);
    await show(tester, ZxCameraPreview(other, onLayout: told.add));
    await tester.pump();
    expect(told, hasLength(2));
  });

  testWidgets('takes the shape of the picture where the space has no end', (
    tester,
  ) async {
    Size size() => tester.getSize(find.byType(ZxCameraPreview));

    // Before a camera is open, the shape that was asked for.
    await show(
      tester,
      ListView(children: [ZxCameraPreview(camera), const Text('under')]),
    );
    expect(tester.takeException(), isNull);
    expect(size(), const Size(800, 450));
    await show(
      tester,
      MediaQuery(
        data: const MediaQueryData(size: Size(600, 800)),
        child: ListView(children: [ZxCameraPreview(camera)]),
      ),
    );
    expect(size().height, closeTo(800 * 16 / 9, 1e-6));

    await open(tester);
    await show(tester, ListView(children: [ZxCameraPreview(camera)]));
    expect(size().height, closeTo(800 * 16 / 9, 1e-6));
    expect(pictureRect(tester).size, size());

    // The other way round, and the shape stays that of the last picture.
    await show(tester, Row(children: [ZxCameraPreview(camera)]));
    expect(size().width, closeTo(600 * 9 / 16, 1e-6));
    expect(size().height, 600);
    await camera.close();
    await tester.pump();
    expect(_picture, findsNothing);
    expect(size().width, closeTo(600 * 9 / 16, 1e-6));

    // No end either way: the size of the picture, here of the one asked for,
    // as the preview is a new one.
    await show(
      tester,
      UnconstrainedBox(
        clipBehavior: Clip.hardEdge,
        child: ZxCameraPreview(camera),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(size(), const Size(1920, 1080));
  });

  testWidgets('is at the start of the line, where the text runs', (
    tester,
  ) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.rtl,
        child: ZxCameraPreview(
          camera,
          fit: BoxFit.contain,
          alignment: AlignmentDirectional.centerStart,
        ),
      ),
    );
    await open(tester);
    const width = 600 * 9 / 16;
    expect(
      pictureRect(tester),
      within(
        distance: 1e-6,
        from: const Rect.fromLTWH(800 - width, 0, width, 600),
      ),
    );
  });

  testWidgets('a camera without a preview has a layout', (tester) async {
    await camera.configure(const ZxCameraConfig(preview: false));
    await show(
      tester,
      ZxCameraPreview(
        camera,
        placeholder: const Text('off'),
        overlayBuilder: (context, layout) => const Text('overlay'),
      ),
    );
    await open(tester);
    platform.running!.listener.onView(const CameraView(geometry));
    await tester.pump();
    expect(find.text('off'), findsOneWidget);
    expect(find.text('overlay'), findsOneWidget);
  });

  testWidgets('on a page that covers another one, and goes', (tester) async {
    final navigator = GlobalKey<NavigatorState>();
    PageRoute<void> page() =>
        PageRouteBuilder(pageBuilder: (_, _, _) => const _Page());
    await show(
      tester,
      Navigator(key: navigator, onGenerateRoute: (_) => page()),
    );
    await tester.pumpAndSettle();
    expect(platform.log, ['open back', 'start']);

    unawaited(navigator.currentState!.push(page()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(platform.cameras, hasLength(2));

    platform.takeLog();
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(platform.log, ['close back', 'start']);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(platform.cameras, isEmpty);
  });

  testWidgets('can show another camera', (tester) async {
    await show(tester, ZxCameraPreview(camera));
    await open(tester);
    final other = ZxCamera();
    addTearDown(other.dispose);
    await show(tester, ZxCameraPreview(other));
    expect(_picture, findsNothing);
  });
}

/// Opens a camera when it comes, and disposes of it when it goes.
class _Page extends StatefulWidget {
  const _Page();

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  final ZxCamera _camera = ZxCamera();

  @override
  void initState() {
    super.initState();
    unawaited(_camera.open());
  }

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _camera,
    builder: (_, _, _) => ZxCameraPreview(_camera),
  );
}
