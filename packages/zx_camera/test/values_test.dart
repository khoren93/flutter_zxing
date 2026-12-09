import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zx_camera/zx_camera.dart';

/// The values are equal to themselves and to copies, and to no other one.
void expectDistinct<T extends Object>(List<T> Function() create) {
  final values = create();
  final copies = create();
  for (final (i, value) in values.indexed) {
    for (final (j, copy) in copies.indexed) {
      expect(value == copy, i == j, reason: '$value and $copy');
    }
    expect(value.hashCode, copies[i].hashCode);
    expect('$value', isNot(startsWith('Instance of')));
  }
}

void main() {
  // Not constants, which would be identical.
  final one = DateTime.now().year > 0 ? 1 : 0;

  ZxCameraMode mode({int? width, int height = 2, double min = 3}) =>
      ZxCameraMode(
        width: width ?? one,
        height: height,
        minFrameRate: min,
        maxFrameRate: 4,
      );

  test('modes', () {
    expectDistinct(
      () => [
        mode(),
        mode(width: 9),
        mode(height: 9),
        mode(min: 9),
        ZxCameraMode(width: one, height: 2, minFrameRate: 3, maxFrameRate: 9),
      ],
    );
  });

  test('devices', () {
    ZxCameraDevice device({
      String id = 'id',
      String name = 'name',
      ZxCameraFacing facing = ZxCameraFacing.back,
      List<ZxCameraMode> modes = const [],
      double? minZoom,
      double maxZoom = 1,
      List<double> lensZooms = const [1],
      bool hasTorch = false,
      bool canFocus = false,
      double minExposureOffset = 0,
      double maxExposureOffset = 0,
    }) => ZxCameraDevice(
      id: id,
      name: name,
      facing: facing,
      modes: modes,
      minZoom: minZoom ?? one.toDouble(),
      maxZoom: maxZoom,
      lensZooms: lensZooms,
      hasTorch: hasTorch,
      canFocus: canFocus,
      minExposureOffset: minExposureOffset,
      maxExposureOffset: maxExposureOffset,
    );

    expectDistinct(
      () => [
        device(),
        device(id: 'other'),
        device(name: 'other'),
        device(facing: ZxCameraFacing.front),
        device(modes: [mode()]),
        device(minZoom: 0.5),
        device(maxZoom: 2),
        device(lensZooms: [1, 2]),
        device(hasTorch: true),
        device(canFocus: true),
        device(minExposureOffset: -1),
        device(maxExposureOffset: 1),
      ],
    );
  });

  test('configs', () {
    ZxCameraConfig config() =>
        ZxCameraConfig(resolution: ZxCameraResolution(one, 1));

    expectDistinct(
      () => [
        config(),
        config().copyWith(selector: ZxCameraSelector.front),
        config().copyWith(selector: ZxCameraSelector.device('$one')),
        config().copyWith(resolution: ZxCameraResolution.hd),
        config().copyWith(resolution: ZxCameraResolution(one, 2)),
        config().copyWith(frameRate: ZxFrameRate(one.toDouble())),
        config().copyWith(frameRate: ZxFrameRate.range(one.toDouble(), 30)),
        config().copyWith(mirror: ZxMirror.never),
        config().copyWith(preview: false),
        config().copyWith(matchPreviewColors: false),
      ],
    );
    final all = config().copyWith(
      selector: ZxCameraSelector.front,
      resolution: ZxCameraResolution.hd,
      frameRate: const ZxFrameRate(5),
      mirror: ZxMirror.always,
      preview: false,
      matchPreviewColors: false,
    );
    expect(all.copyWith(), all);
  });

  test('states', () {
    const error = ZxCameraException(ZxCameraErrorCode.failed);
    ZxCameraState state({
      ZxCameraStatus status = ZxCameraStatus.running,
      ZxCameraDevice? device,
      ZxFrameGeometry? geometry,
      double? zoom,
      bool torch = false,
      double exposureOffset = 0,
      ZxCameraInterruption? interruption,
      ZxCameraException? error,
    }) => ZxCameraState(
      status: status,
      device: device,
      geometry: geometry,
      zoom: zoom ?? one.toDouble(),
      torch: torch,
      exposureOffset: exposureOffset,
      interruption: interruption,
      error: error,
    );

    expectDistinct(
      () => [
        state(),
        state(status: ZxCameraStatus.closed),
        state(
          device: const ZxCameraDevice(
            id: 'id',
            name: 'name',
            facing: ZxCameraFacing.back,
          ),
        ),
        state(geometry: ZxFrameGeometry(width: one, height: 1)),
        state(geometry: ZxFrameGeometry(width: one, height: 2)),
        state(geometry: ZxFrameGeometry(width: one, height: 1, rotation: 90)),
        state(geometry: ZxFrameGeometry(width: one, height: 1, mirrored: true)),
        state(
          geometry: ZxFrameGeometry(
            width: one,
            height: 1,
            region: const Rect.fromLTRB(0, 0, 1, 0.5),
          ),
        ),
        state(zoom: 2),
        state(torch: true),
        state(exposureOffset: 1),
        state(interruption: ZxCameraInterruption.inUse),
        state(error: error),
      ],
    );
  });

  test('stats', () {
    expectDistinct(
      () => [
        ZxCameraStats(delivered: one - 1),
        ZxCameraStats(delivered: one),
        ZxCameraStats(lost: one),
        ZxCameraStats(held: one),
        ZxCameraStats(frameRate: one * 30),
      ],
    );
    expectDistinct(
      () => [
        ZxTaskStats(processed: one - 1),
        ZxTaskStats(processed: one),
        ZxTaskStats(skipped: one),
        ZxTaskStats(failed: one),
        ZxTaskStats(resultsLost: one),
        ZxTaskStats(processingTime: Duration(milliseconds: one)),
        ZxTaskStats(latency: Duration(milliseconds: one)),
      ],
    );
    expect('${ZxTaskStats(processed: one)}', contains('processed: 1'));
    expect('${ZxCameraStats(frameRate: one * 30)}', contains('30.0'));
  });

  test('errors', () {
    expectDistinct(
      () => [
        ZxCameraException(ZxCameraErrorCode.values[one]),
        ZxCameraException(ZxCameraErrorCode.values[one], 'why $one'),
        ZxCameraException(ZxCameraErrorCode.values[one + 1]),
      ],
    );
  });

  test('a resolution given upright is the same in landscape', () {
    expect(ZxCameraResolution(1080 * one, 1920), ZxCameraResolution.fullHd);
    expect(
      (ZxCameraResolution(480, 640 * one).width, ZxCameraResolution.vga.height),
      (640, 480),
    );
    expect(ZxCameraResolution(one * 500, 500).width, 500);
  });

  test('what cannot be is refused where it is made', () {
    expect(() => ZxCameraResolution(one - 1, 480), throwsAssertionError);
    expect(() => ZxCameraResolution(640, -one), throwsAssertionError);
    expect(() => ZxFrameRate(one - 1), throwsAssertionError);
    expect(() => ZxFrameRate.range(one * 30, 15), throwsAssertionError);
    expect(() => ZxFrameRate.range(one - 1, 15), throwsAssertionError);
    expect(ZxFrameRate.range(one * 15, 30).min, 15);
  });

  test('layouts', () {
    ZxPreviewLayout layout({double width = 100, BoxFit fit = BoxFit.cover}) =>
        ZxPreviewLayout(
          pictureSize: const Size(10, 20),
          viewSize: Size(width, 100),
          fit: fit,
        );

    expectDistinct(
      () => [layout(), layout(width: 200), layout(fit: BoxFit.contain)],
    );
  });
}
