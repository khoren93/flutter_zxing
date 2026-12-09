// Diagnostics: every test on both plugins, one after the other. Each run
// waits for a cool phone, opens its camera, waits 5 s for it to settle and
// measures 25 s (ZX_MEASURE): a hot phone lowers its clocks, and the numbers. The plugins
// take turns within a test, and the order changes from test to test, so that
// a phone that warms up favors neither.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'lanes.dart';
import 'meter.dart';
import 'report.dart';
import 'system.dart';
import 'works.dart';

/// What a run is doing.
enum Phase { cooling, freeing, opening, settling, measuring }

/// How hot the phone is, on the scale of Android's thermal status: 0 none,
/// 1 light, 2 moderate, 3 severe, 4 critical and up; null where the platform
/// does not tell.
Future<int?> heat() =>
    screen.invokeMethod<int>('heat').then((v) => v, onError: (_) => null);

/// Keeps the screen on, frees the Java heap and tells the heat: MainActivity
/// and AppDelegate.
/// On a Mac it also hides the app and shows it again, keeps the Mac awake and
/// tells the heat: MainFlutterWindow; on Windows and Linux it also keeps the
/// screen on: flutter_window.cpp and my_application.cc.
const screen = MethodChannel('zx_camera_example/screen');

/// Only the tests named here, such as `edges,rgba`; all of the set by
/// default.
const _tests = String.fromEnvironment('ZX_TESTS');

/// Seconds a run measures: 25, fewer for a quick check (`make perf QUICK=1`).
const _measureSeconds = int.fromEnvironment('ZX_MEASURE', defaultValue: 25);

/// The plugins to compare, such as `zx`; all of this platform by default.
const _sides = String.fromEnvironment('ZX_SIDES');

/// The set of tests diagnostics runs at start, `make perf`: pixel, real or
/// all.
const startSet = String.fromEnvironment('ZX_SET', defaultValue: 'pixel');

/// Which tests to run.
enum TestSet {
  real('Real tasks'),
  pixel('Pixel work'),
  all('Everything');

  const TestSet(this.label);

  /// Its name.
  final String label;

  /// Its tests, in order.
  List<Work> get works => switch (this) {
    // The preview alone too: what a frame costs beyond it.
    real => [Work.none, ...WorkGroup.real.works],
    pixel => WorkGroup.pixel.works,
    all => [...WorkGroup.pixel.works, ...WorkGroup.real.works],
  };

  /// What its tests are, in words.
  String get description => switch (this) {
    real => WorkGroup.real.description,
    pixel => WorkGroup.pixel.description,
    all => 'Both sets, one after the other',
  };

  /// The sets that run here: the pixel work alone on the web.
  static List<TestSet> get here => [
    for (final set in values)
      if (!kIsWeb || set == pixel) set,
  ];

  /// About how long it takes, with every plugin of this platform.
  Duration get length =>
      Diagnostics.perRun * (works.length * Diagnostics.sides.length);
}

/// A diagnostics in progress.
class Diagnostics extends ChangeNotifier {
  /// Plans every test of [set] on every plugin this platform has.
  Diagnostics([this.set = TestSet.all])
    : plan = [
        for (final (i, work) in set.works.indexed)
          if (_tests.isEmpty || _tests.split(',').contains(work.name))
            for (final side in i.isEven ? sides : sides.reversed) (work, side),
      ];

  /// The tests it runs.
  final TestSet set;

  /// The plugins it compares: those of this platform, as ZX_SIDES names them.
  static List<Side> get sides => [
    for (final side in Side.available)
      if (_sides.isEmpty || _sides.split(',').contains(side.name)) side,
  ];

  /// Its tests, in order.
  List<Work> get works => [
    for (final (work, side) in plan)
      if (side == plan.first.$2) work,
  ];

  /// About how long one run takes, all told.
  static const perRun = Duration(seconds: 9 + _measureSeconds);

  /// Time to settle, not measured.
  static const settle = Duration(seconds: 5);

  /// Time measured.
  static const measure = Duration(seconds: _measureSeconds);

  /// Time for the memory freed before a run to go back to the system.
  static const free = Duration(seconds: 2);

  /// Time for the app to settle before the first run, after its start.
  static const warmUp = Duration(seconds: 5);

  /// The most a run waits for the phone to cool to [cool].
  static const coolDown = Duration(minutes: 3);

  /// The heat a run starts at, at most: light.
  static const cool = 1;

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
    const perRun = Diagnostics.perRun;
    final rest = plan.length - index - 1;
    final now = switch (phase) {
      Phase.cooling || Phase.freeing || Phase.opening => perRun,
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
      system: systemName(),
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
    phase = Phase.cooling;
    measured = 0;
    notifyListeners();
    final cooling = Stopwatch()..start();
    var heatBefore = await heat();
    while (heatBefore != null &&
        heatBefore > cool &&
        cooling.elapsed < coolDown) {
      if (!await _pause(const Duration(seconds: 5))) return null;
      heatBefore = await heat();
    }
    phase = Phase.freeing;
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
        heat: (heatBefore, await heat()),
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
