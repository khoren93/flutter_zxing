// What the comparison measures: the app's CPU time, its memory, and the
// frames the work has finished, once a second.
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import 'lanes.dart';
import 'works.dart';

/// One reading: totals so far.
class Sample {
  /// Creates a reading.
  const Sample({
    required this.time,
    required this.cpu,
    required this.memory,
    required this.done,
    required this.slowFrames,
    required this.workTime,
    required this.copyTime,
    this.energy,
  });

  /// Takes a reading of [lane] now.
  factory Sample.now(Lane? lane, Stopwatch clock) => Sample(
    time: clock.elapsedMicroseconds / 1e6,
    cpu: cpuSeconds(),
    memory: ProcessInfo.currentRss,
    done: lane?.done ?? 0,
    slowFrames: SlowFrames.count,
    workTime: (lane?.workTime.inMicroseconds ?? 0) / 1000,
    copyTime: (lane?.copyTime.inMicroseconds ?? 0) / 1000,
    energy: energyJoules(),
  );

  /// Seconds since the clock started.
  final double time;

  /// CPU time of the app so far, in seconds.
  final double cpu;

  /// The app's resident memory now, in bytes.
  final int memory;

  /// Frames the work has finished so far.
  final int done;

  /// UI frames that took longer than a frame at 60 Hz to build or draw.
  final int slowFrames;

  /// Milliseconds the work took on a frame, averaged over the last second.
  final double workTime;

  /// Milliseconds the copy to native memory took, likewise.
  final double copyTime;

  /// Energy the app has used so far, as the system counts it, in joules;
  /// null where it does not.
  final double? energy;

  /// As JSON.
  List<num> toJson() => [
    time,
    cpu,
    memory,
    done,
    slowFrames,
    workTime,
    copyTime,
    energy ?? -1,
  ];

  /// From JSON.
  static Sample fromJson(Object? json) {
    final v = (json! as List).cast<num>();
    return Sample(
      time: v[0].toDouble(),
      cpu: v[1].toDouble(),
      memory: v[2].toInt(),
      done: v[3].toInt(),
      slowFrames: v[4].toInt(),
      workTime: v[5].toDouble(),
      copyTime: v[6].toDouble(),
      energy: v.length > 7 && v[7] >= 0 ? v[7].toDouble() : null,
    );
  }
}

/// What a stretch of readings says.
class Reading {
  /// Creates a reading.
  const Reading({
    required this.cpu,
    required this.memory,
    required this.rate,
    required this.frameCost,
    this.energy,
  });

  /// The numbers from [from] to [to].
  factory Reading.between(Sample from, Sample to) {
    final seconds = to.time - from.time;
    final done = to.done - from.done;
    final cpu = seconds <= 0 ? 0.0 : (to.cpu - from.cpu) / seconds;
    return Reading(
      cpu: cpu * 100,
      memory: to.memory / (1024 * 1024),
      rate: seconds <= 0 ? 0 : done / seconds,
      frameCost: done <= 0 ? null : (to.cpu - from.cpu) / done * 1000,
      energy: switch ((from.energy, to.energy)) {
        (final a?, final b?) when seconds > 0 => (b - a) / seconds * 1000,
        _ => null,
      },
    );
  }

  /// CPU of the app: 100 % is one core busy all the time.
  final double cpu;

  /// The app's memory, in MB.
  final double memory;

  /// Frames the work finished a second.
  final double rate;

  /// CPU milliseconds the app spends on a frame, or null with no frames.
  final double? frameCost;

  /// The app's power, as the system counts it, in mW; null where it does not.
  final double? energy;
}

/// Counts UI frames slower than 60 Hz.
abstract final class SlowFrames {
  static int count = 0;
  static bool _started = false;

  /// Starts counting.
  static void start() {
    if (_started) return;
    _started = true;
    SchedulerBinding.instance.addTimingsCallback(_timings);
  }

  static void _timings(List<FrameTiming> timings) {
    for (final timing in timings) {
      // As Flutter's tools count jank: building or drawing it took longer
      // than a frame at 60 Hz.
      const frame = Duration(microseconds: 16667);
      if (timing.buildDuration > frame || timing.rasterDuration > frame) {
        count++;
      }
    }
  }
}

/// Readings of a lane every second, for the live numbers: over the last two
/// seconds, so that they hold still enough to read.
class LiveMeter extends ValueNotifier<Reading?> {
  /// Starts reading [lane] (none: only the app).
  LiveMeter() : super(null) {
    SlowFrames.start();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  late final Timer _timer;
  final Stopwatch _clock = Stopwatch()..start();
  final List<Sample> _samples = [];
  Lane? _lane;

  /// The lane read: readings start again.
  set lane(Lane? lane) {
    _lane = lane;
    _samples.clear();
    value = null;
  }

  void _tick() {
    _samples.add(Sample.now(_lane, _clock));
    if (_samples.length > 3) _samples.removeAt(0);
    if (_samples.length >= 2) {
      value = Reading.between(_samples.first, _samples.last);
    }
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }
}
