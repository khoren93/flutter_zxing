// Diagnostics: every test on both plugins, one after the other. Each run
// opens its camera, waits 5 s for it to settle and measures 25 s. The plugins
// take turns within a test, and the order changes from test to test, so that
// a phone that warms up favors neither.
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'lanes.dart';
import 'meter.dart';
import 'report.dart';
import 'works.dart';

/// What a run is doing.
enum Phase { freeing, opening, settling, measuring }

/// Keeps the screen on, and frees the Java heap: MainActivity and AppDelegate.
/// On a Mac it hides the app and shows it again: MainFlutterWindow.
const screen = MethodChannel('zx_camera_example/screen');

/// Only the tests named here, such as `edges,rgba`; all by default.
const _tests = String.fromEnvironment('ZX_TESTS');

/// A diagnostics in progress.
class Diagnostics extends ChangeNotifier {
  /// Plans every test on every plugin this platform has.
  Diagnostics()
    : plan = [
        for (final (i, work) in Work.values.indexed)
          if (_tests.isEmpty || _tests.split(',').contains(work.name))
            for (final side
                in i.isEven ? Side.available : Side.available.reversed)
              (work, side),
      ];

  /// Time to settle, not measured.
  static const settle = Duration(seconds: 5);

  /// Time measured.
  static const measure = Duration(seconds: 25);

  /// Time for the memory freed before a run to go back to the system.
  static const free = Duration(seconds: 2);

  /// Time for the app to settle before the first run, after its start.
  static const warmUp = Duration(seconds: 5);

  /// The runs, in order.
  final List<(Work, Side)> plan;

  /// The run going on.
  int index = 0;

  /// What it is doing.
  Phase phase = Phase.freeing;

  /// Seconds of it measured.
  int measured = 0;

  /// Its camera.
  Lane? lane;

  /// The runs done.
  final List<Run> runs = [];

  bool _cancelled = false;
  Completer<void>? _wait;
  final Stopwatch _clock = Stopwatch()..start();

  /// Whether it was cancelled.
  bool get cancelled => _cancelled;

  /// About how long it still takes.
  Duration get left {
    final perRun = free + settle + measure + const Duration(seconds: 2);
    final rest = plan.length - index - 1;
    final now = switch (phase) {
      Phase.freeing || Phase.opening => perRun,
      Phase.settling => measure + const Duration(seconds: 3),
      Phase.measuring => measure - Duration(seconds: measured),
    };
    return perRun * rest + now;
  }

  /// The run of [work] on [side] done so far.
  Run? run(Work work, Side side) {
    for (final run in runs) {
      if (run.work == work && run.side == side) return run;
    }
    return null;
  }

  /// Runs it all; null if it was cancelled.
  Future<Report?> start() async {
    notifyListeners();
    if (!await _pause(warmUp)) return null;
    for (index = 0; index < plan.length && !_cancelled; index++) {
      final (work, side) = plan[index];
      final run = await _run(work, side);
      if (run == null) break;
      runs.add(run);
      notifyListeners();
    }
    if (_cancelled) return null;
    final report = Report(
      time: DateTime.now(),
      device: deviceModel(),
      system: '${Platform.operatingSystem} ${Platform.operatingSystemVersion}',
      build: kReleaseMode
          ? 'release'
          : kProfileMode
          ? 'profile'
          : 'debug',
      runs: runs,
    );
    await report.save();
    return report;
  }

  Future<Run?> _run(Work work, Side side) async {
    phase = Phase.freeing;
    measured = 0;
    notifyListeners();
    // What the run before left goes back to the system first: the memory of
    // a run is what it adds to this.
    await screen.invokeMethod<void>('trim').catchError((_) {});
    trimMemory();
    if (!await _pause(free)) return null;
    final before = Sample.now(null, _clock).memory;
    final lane = side.lane(work);
    this.lane = lane;
    phase = Phase.opening;
    notifyListeners();
    try {
      await lane.open();
      phase = Phase.settling;
      notifyListeners();
      if (!await _pause(settle)) return null;
      final samples = [Sample.now(lane, _clock)];
      phase = Phase.measuring;
      notifyListeners();
      for (measured = 0; measured < measure.inSeconds;) {
        if (!await _pause(const Duration(seconds: 1))) return null;
        samples.add(Sample.now(lane, _clock));
        measured++;
        notifyListeners();
      }
      final error = lane.error.value;
      return Run(
        work: work,
        side: side,
        samples: samples,
        before: before,
        facts: lane.facts,
        error: error?.toString(),
      );
    } catch (error) {
      return _cancelled
          ? null
          : Run(
              work: work,
              side: side,
              samples: const [],
              error: error.toString(),
            );
    } finally {
      this.lane = null;
      notifyListeners();
      await lane.close().catchError((_) {});
    }
  }

  /// Waits; false if cancelled meanwhile.
  Future<bool> _pause(Duration time) async {
    final wait = _wait = Completer<void>();
    final timer = Timer(time, wait.complete);
    await wait.future;
    timer.cancel();
    return !_cancelled;
  }

  /// Stops it.
  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    final wait = _wait;
    if (wait != null && !wait.isCompleted) wait.complete();
    notifyListeners();
  }
}
