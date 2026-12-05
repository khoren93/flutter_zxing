import 'package:flutter_test/flutter_test.dart';
import 'package:zx_camera_example/src/lanes.dart';
import 'package:zx_camera_example/src/meter.dart';
import 'package:zx_camera_example/src/report.dart';
import 'package:zx_camera_example/src/works.dart';

/// A run of [seconds] using [cpu] of a core, [rate] frames a second.
Run run(
  Work work,
  Side side, {
  required double cpu,
  double rate = 0,
  int seconds = 25,
  double copy = 0,
  int beforeMb = 90,
  double? milliwatts,
}) => Run(
  work: work,
  side: side,
  samples: [
    for (var s = 0; s <= seconds; s++)
      Sample(
        time: s.toDouble(),
        cpu: cpu * s,
        memory: (100 + s) * 1024 * 1024,
        done: (rate * s).round(),
        slowFrames: 0,
        workTime: 1,
        copyTime: copy,
        energy: milliwatts == null ? null : milliwatts * s / 1000,
      ),
  ],
  before: beforeMb * 1024 * 1024,
  facts: const CameraFacts(width: 1920, height: 1080, format: 'NV21'),
);

void main() {
  final report = Report(
    time: DateTime.utc(2026, 12, 5),
    device: 'Phone',
    system: 'android 13',
    build: 'profile',
    runs: [
      run(Work.none, Side.zx, cpu: 0.10),
      run(Work.frames, Side.zx, cpu: 0.13, rate: 30),
      run(Work.edges, Side.zx, cpu: 0.25, rate: 30, milliwatts: 47),
      run(Work.none, Side.plugin, cpu: 0.11),
      run(Work.frames, Side.plugin, cpu: 0.41, rate: 30),
      run(
        Work.edges,
        Side.plugin,
        cpu: 0.80,
        rate: 20,
        copy: 4,
        milliwatts: 108,
      ),
      const Run(
        work: Work.blur,
        side: Side.plugin,
        samples: [],
        error: 'failed',
      ),
    ],
  );

  test('a run gives CPU, frames and memory', () {
    final edges = report.run(Work.edges, Side.zx)!;
    expect(edges.cpu, closeTo(25, 1e-9));
    expect(edges.rate, closeTo(30, 1e-9));
    expect(edges.memory, closeTo(113, 1e-9));
    expect(edges.memoryPeak, closeTo(125, 1e-9));
    // 113 MB of the run beyond the 90 MB the app had before it.
    expect(edges.memoryAdded, closeTo(23, 1e-9));
  });

  test('a frame costs the CPU beyond the preview', () {
    // (0.25 - 0.10) s a second / 30 frames = 5 ms.
    expect(report.frameCost(Work.edges, Side.zx), closeTo(5, 1e-9));
    // (0.80 - 0.11) / 20 = 34.5 ms.
    expect(report.frameCost(Work.edges, Side.plugin), closeTo(34.5, 1e-9));
    expect(report.delivery(Side.zx), closeTo(1, 1e-9));
    expect(report.delivery(Side.plugin), closeTo(10, 1e-9));
  });

  test('a run gives the power the system counted', () {
    expect(report.hasEnergy, isTrue);
    expect(report.run(Work.edges, Side.zx)!.energy, closeTo(47, 1e-9));
    expect(report.run(Work.none, Side.zx)!.energy, isNull);
    final back = Report.fromJson(report.toJson());
    expect(back.run(Work.edges, Side.plugin)!.energy, closeTo(108, 1e-9));
    expect(back.run(Work.none, Side.plugin)!.energy, isNull);
  });

  test('a failed run has no numbers', () {
    expect(report.run(Work.blur, Side.plugin), isNull);
    expect(report.frameCost(Work.blur, Side.plugin), isNull);
  });

  test('JSON keeps it all', () {
    final back = Report.fromJson(report.toJson());
    expect(back.device, 'Phone');
    expect(back.runs, hasLength(report.runs.length));
    expect(back.frameCost(Work.edges, Side.plugin), closeTo(34.5, 1e-9));
    expect(back.run(Work.edges, Side.plugin)!.copyTime, closeTo(4, 1e-9));
    expect(back.run(Work.edges, Side.zx)!.memoryAdded, closeTo(23, 1e-9));
    expect(back.run(Work.edges, Side.zx)!.facts.toString(), '1920×1080 NV21');
    expect(back.runs.last.error, 'failed');
  });

  test('memory freed during a run adds nothing', () {
    final freed = run(Work.edges, Side.zx, cpu: 0.2, beforeMb: 130);
    expect(freed.memoryAdded, 0);
  });
}
