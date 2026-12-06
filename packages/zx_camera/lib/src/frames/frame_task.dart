import 'package:meta/meta.dart';

/// A running frame processor: its results and its settings.
///
/// A task belongs to the camera object, not to the opened camera: it keeps
/// running while the camera is closed, opened again or exchanged for another
/// one, until [cancel] or `ZxCamera.dispose`.
abstract base class ZxFrameTask<R extends Object> {
  /// For the tasks of this package.
  @internal
  ZxFrameTask.base();

  /// Completes when the processor gets frames: at once for a native one, when
  /// its isolate has started for one in Dart. Also when the task has ended;
  /// never with an error.
  Future<void> get started;

  /// The results and the errors of the processor, in order; closed when the
  /// task ends.
  ///
  /// A broadcast stream: what comes while nobody listens is lost. The results
  /// of the last 8 frames that had any wait for a busy isolate; older ones are
  /// dropped, see [ZxTaskStats.resultsLost].
  Stream<R> get results;

  /// Whether the processor gets frames. Turning it off costs nothing to undo.
  ///
  /// Once it is off no result comes, not even of a frame in work, until it is
  /// on again and has a new frame.
  bool get enabled;
  set enabled(bool value);

  /// The most frames per second the processor gets, evenly spread; `null`
  /// gives it all it can handle.
  double? get maxRate;
  set maxRate(double? value);

  /// Sends a message to the processor, which gets it between two frames: a
  /// `Uint8List` for a native processor, anything sendable between isolates
  /// for one in Dart. Throws an [ArgumentError] if it is not, and an
  /// [UnsupportedError] if a native processor takes no messages. Does nothing
  /// when the task is cancelled.
  void send(Object? message);

  /// What the processor has done so far.
  ZxTaskStats get stats;

  /// Completes when the task has ended: normally after [cancel], with the error
  /// if it did not start or its isolate died.
  Future<void> get done;

  /// Ends the task: waits for the frame in work, stops the processor and frees
  /// it. A processor in Dart whose future does not complete within 5 seconds is
  /// ended without stopping.
  Future<void> cancel();
}

/// What a frame processor has done since it was added.
@immutable
final class ZxTaskStats {
  /// Creates stats.
  const ZxTaskStats({
    this.processed = 0,
    this.skipped = 0,
    this.failed = 0,
    this.resultsLost = 0,
    this.processingTime = Duration.zero,
    this.latency = Duration.zero,
  });

  /// Frames processed.
  final int processed;

  /// Frames skipped because the processor was busy; not those left out by
  /// [ZxFrameTask.maxRate] or while it was not [ZxFrameTask.enabled].
  final int skipped;

  /// Frames that ended with an error.
  final int failed;

  /// Results and errors dropped because the isolate that listens was busy.
  final int resultsLost;

  /// Time spent on a frame, averaged over the last second.
  final Duration processingTime;

  /// Time from the capture of a frame to the end of its processing, averaged
  /// over the last second.
  final Duration latency;

  @override
  bool operator ==(Object other) =>
      other is ZxTaskStats &&
      other.processed == processed &&
      other.skipped == skipped &&
      other.failed == failed &&
      other.resultsLost == resultsLost &&
      other.processingTime == processingTime &&
      other.latency == latency;

  @override
  int get hashCode => Object.hash(
    processed,
    skipped,
    failed,
    resultsLost,
    processingTime,
    latency,
  );

  @override
  String toString() =>
      'ZxTaskStats(processed: $processed, skipped: $skipped, failed: $failed, '
      'resultsLost: $resultsLost, processingTime: $processingTime, '
      'latency: $latency)';
}
