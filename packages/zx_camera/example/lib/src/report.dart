// What diagnostics found: every test on every plugin, with the readings of
// each second, saved as JSON in the app's documents.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'lanes.dart';
import 'meter.dart';
import 'works.dart';

/// One test on one plugin.
class Run {
  /// Creates a run.
  const Run({
    required this.work,
    required this.side,
    required this.samples,
    this.before = 0,
    this.facts,
    this.heat = (null, null),
    this.error,
  });

  /// The test.
  final Work work;

  /// The plugin.
  final Side side;

  /// A reading at the start of the measured part and after every second.
  final List<Sample> samples;

  /// The app's memory before the camera opened, after freeing what the run
  /// before left, in bytes.
  final int before;

  /// The camera's frames.
  final CameraFacts? facts;

  /// How hot the phone was when the run began and when it ended, as
  /// `heat()` tells it.
  final (int?, int?) heat;

  /// Why it failed, if it did.
  final String? error;

  /// Whether it has numbers.
  bool get ok => error == null && samples.length >= 2;

  Reading get _all => Reading.between(samples.first, samples.last);

  /// CPU of the app, 100 % one core.
  double get cpu => _all.cpu;

  /// Frames the work finished a second.
  double get rate => _all.rate;

  /// The app's power, as the system counts it, in mW; null where it does not.
  double? get energy => _all.energy;

  /// The app's memory, the median of the readings, in MB.
  double get memory {
    final values = [for (final s in samples) s.memory]..sort();
    return values[values.length ~/ 2] / (1024 * 1024);
  }

  /// The memory the plugin and the work add to the app: [memory] beyond what
  /// it had before the camera opened, in MB.
  double get memoryAdded =>
      before <= 0 ? memory : math.max(0, memory - before / (1024 * 1024));

  /// The most memory the app had, in MB.
  double get memoryPeak =>
      samples.map((s) => s.memory).reduce(math.max) / (1024 * 1024);

  /// UI frames slower than 60 Hz a second.
  double get slowFrames {
    final seconds = samples.last.time - samples.first.time;
    return seconds <= 0
        ? 0
        : (samples.last.slowFrames - samples.first.slowFrames) / seconds;
  }

  /// What the work took on a frame by its own clock, in ms.
  double get workTime => _mean([for (final s in samples.skip(1)) s.workTime]);

  /// What the copy to native memory took on a frame, in ms.
  double get copyTime => _mean([for (final s in samples.skip(1)) s.copyTime]);

  static double _mean(List<double> values) =>
      values.isEmpty ? 0 : values.reduce((a, b) => a + b) / values.length;

  /// As JSON.
  Map<String, Object?> toJson() => {
    'work': work.name,
    'side': side.name,
    if (facts != null) 'camera': facts!.toJson(),
    if (error != null) 'error': error,
    if (heat.$1 != null) 'heatBefore': heat.$1,
    if (heat.$2 != null) 'heatAfter': heat.$2,
    if (ok) ...{
      'cpuPercent': _round(cpu),
      'framesPerSecond': _round(rate),
      'memoryMb': _round(memory),
      'memoryBeforeMb': _round(before / (1024 * 1024)),
      'memoryAddedMb': _round(memoryAdded),
      'memoryPeakMb': _round(memoryPeak),
      'slowUiFramesPerSecond': _round(slowFrames),
      'workMs': _round(workTime),
      'copyMs': _round(copyTime),
      if (energy case final energy?) 'energyMw': _round(energy),
    },
    'samples': [for (final s in samples) s.toJson()],
  };

  /// From JSON.
  static Run fromJson(Map<String, Object?> json) => Run(
    work: Work.values.byName(json['work']! as String),
    side: Side.values.byName(json['side']! as String),
    samples: [for (final s in json['samples']! as List) Sample.fromJson(s)],
    before: ((json['memoryBeforeMb'] as num? ?? 0) * 1024 * 1024).round(),
    facts: CameraFacts.fromJson(json['camera']),
    heat: (json['heatBefore'] as int?, json['heatAfter'] as int?),
    error: json['error'] as String?,
  );
}

double _round(double value) => (value * 100).round() / 100;

/// All the runs of one diagnostics.
class Report {
  /// Creates a report.
  const Report({
    required this.time,
    required this.device,
    required this.system,
    required this.build,
    required this.runs,
  });

  /// When it was made.
  final DateTime time;

  /// The phone.
  final String device;

  /// Its operating system.
  final String system;

  /// debug, profile or release.
  final String build;

  /// Every test on every plugin.
  final List<Run> runs;

  /// The tests it has, in the order they ran.
  List<Work> get works => [
    for (final work in Work.values)
      if (runs.any((run) => run.work == work)) work,
  ];

  /// The run of [work] on [side], if it has numbers.
  Run? run(Work work, Side side) {
    for (final run in runs) {
      if (run.work == work && run.side == side && run.ok) return run;
    }
    return null;
  }

  /// CPU milliseconds a frame of [work] costs on [side], beyond the preview:
  /// what getting the frame and the work on it take.
  double? frameCost(Work work, Side side) {
    final run = this.run(work, side);
    final preview = this.run(Work.none, side);
    if (run == null || preview == null || run.rate <= 0) return null;
    return math.max(0, (run.cpu - preview.cpu) / 100 / run.rate * 1000);
  }

  /// What getting a frame costs on [side], in CPU milliseconds.
  double? delivery(Side side) => frameCost(Work.frames, side);

  /// As JSON.
  Map<String, Object?> toJson() => {
    'time': time.toIso8601String(),
    'device': device,
    'system': system,
    'build': build,
    'warmSeconds': 5,
    'measuredSeconds': 25,
    'energy': 'energyMw: the app as the system estimates it (Apple: task_energy, which counts the kind of core and the clock); not the camera hardware',
    'memory': 'memoryAddedMb: the median of a run beyond memoryBeforeMb, taken after freeing what the run before left',
    'sampleColumns': [
      'seconds',
      'cpuSeconds',
      'memoryBytes',
      'framesDone',
      'slowUiFrames',
      'workMs',
      'copyMs',
      'energyJoules (-1: not counted)',
    ],
    'runs': [for (final run in runs) run.toJson()],
  };

  /// Whether the system counted energy.
  bool get hasEnergy => runs.any((run) => run.ok && run.energy != null);

  /// From JSON.
  static Report fromJson(Map<String, Object?> json) => Report(
    time: DateTime.parse(json['time']! as String),
    device: json['device']! as String,
    system: json['system']! as String,
    build: json['build']! as String,
    runs: [
      for (final run in json['runs']! as List)
        Run.fromJson(run as Map<String, Object?>),
    ],
  );

  static Future<File> _file() async => File(
    '${(await getApplicationDocumentsDirectory()).path}/zx_camera_diagnostics.json',
  );

  /// Saves it as the last report.
  Future<void> save() async {
    final text = const JsonEncoder.withIndent(' ').convert(toJson());
    await (await _file()).writeAsString(text);
    // For `make perf`, which reads the log: in base64, so that no log trims it.
    final coded = base64.encode(utf8.encode(jsonEncode(toJson())));
    const size = 800;
    for (var i = 0; i < coded.length; i += size) {
      debugPrint(
        'ZXREPORT ${coded.substring(i, math.min(coded.length, i + size))}',
      );
    }
    debugPrint('ZXREPORT END');
  }

  /// The last report, if there is one that this version can read.
  static Future<Report?> load() async {
    try {
      final file = await _file();
      if (!file.existsSync()) return null;
      return fromJson(
        jsonDecode(await file.readAsString()) as Map<String, Object?>,
      );
    } catch (_) {
      return null;
    }
  }
}
