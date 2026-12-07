import 'dart:async';

import 'frame.dart';

/// Processes the frames of a camera in a background isolate.
///
/// `ZxCamera.addProcessor` creates it there, so it can hold what cannot be sent
/// between isolates: models, native handles, buffers. On the web it runs in
/// the isolate of the app, which has no other that could read the frames.
///
/// Methods of plugins can be called from it. Streams and callbacks of plugins
/// and `rootBundle` do not work in background isolates: load assets first and
/// hand over their bytes.
///
/// ```dart
/// class FaceDetector extends ZxFrameProcessor<List<Face>> {
///   FaceDetector(this.bytes);
///
///   final Uint8List bytes;
///   late final Model _model;
///
///   @override
///   void start() => _model = Model(bytes);
///
///   @override
///   List<Face> process(ZxFrame frame) =>
///       _model.run(frame.convert(ZxPixelFormat.rgb, width: 320, height: 320));
///
///   @override
///   void stop() => _model.close();
/// }
///
/// final task = camera.addProcessor(() => FaceDetector(bytes));
/// ```
///
/// Extend it, do not implement it: methods may be added.
abstract class ZxFrameProcessor<R extends Object> {
  /// Creates a processor.
  ZxFrameProcessor();

  /// Called once, before anything else. An error ends the task with it, see
  /// `ZxFrameTask.done`.
  FutureOr<void> start() {}

  /// Processes a frame, which is valid until this completes. The result, which
  /// must be sendable between isolates, goes to `ZxFrameTask.results`; `null`
  /// sends nothing.
  ///
  /// Called for one frame at a time: a frame that arrives meanwhile replaces
  /// the one waiting. An error goes to `ZxFrameTask.results` and the next frame
  /// is processed. A future that never completes keeps its frame, and the
  /// processor gets no other.
  FutureOr<R?> process(ZxFrame frame);

  /// A message of `ZxFrameTask.send`, between two frames. An error goes to
  /// `ZxFrameTask.results`.
  void receive(Object? message) {}

  /// Called once after the last frame.
  FutureOr<void> stop() {}
}
