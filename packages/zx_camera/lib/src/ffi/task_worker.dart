import 'dart:async';
import 'dart:collection';
import 'dart:ffi';
import 'dart:isolate';

import 'package:flutter/services.dart';

import '../frames/frame_processor.dart';
import 'bindings.g.dart';
import 'frame_native.dart';

/// What a worker is started with.
final class WorkerStart<R extends Object> {
  /// Creates the start of a worker.
  const WorkerStart({
    required this.task,
    required this.owner,
    required this.ownerIsolate,
    required this.token,
    required this.create,
  });

  /// The address of the task, which expects an isolate.
  final int task;

  /// Where its messages go: a [WorkerReady], a [WorkerStarted] or a
  /// [WorkerFailure], and [WorkerResults].
  final SendPort owner;

  /// The control port of the isolate of the app.
  final SendPort ownerIsolate;

  /// For the methods of plugins.
  final RootIsolateToken? token;

  /// Creates the processor.
  final ZxFrameProcessor<R> Function() create;
}

/// The worker takes commands.
final class WorkerReady {
  /// Creates the message.
  const WorkerReady(this.commands);

  /// Where they go.
  final SendPort commands;
}

/// The processor gets frames.
final class WorkerStarted {
  /// Creates the message.
  const WorkerStarted();
}

/// The worker could not start, and ends.
final class WorkerFailure {
  /// Creates the message.
  const WorkerFailure(this.error, this.stackTrace);

  /// Why.
  final Object error;

  /// Where.
  final StackTrace stackTrace;
}

/// Results, in order. The next ones come when the owner has acknowledged them:
/// so they pile up in the worker, which drops old ones.
final class WorkerResults<R extends Object> {
  /// Creates the message.
  const WorkerResults(this.items);

  /// The results.
  final List<WorkerResult<R>> items;
}

/// A result or an error.
final class WorkerResult<R extends Object> {
  /// A result.
  const WorkerResult.value(this.sequence, R this.value)
    : error = null,
      stackTrace = null;

  /// An error.
  const WorkerResult.error(this.sequence, Object this.error, this.stackTrace)
    : value = null;

  /// The number of the frame; `null` if it is not of a frame.
  final int? sequence;

  /// The result.
  final R? value;

  /// The error.
  final Object? error;

  /// Where.
  final StackTrace? stackTrace;
}

/// What the owner tells a worker.
sealed class WorkerCommand {
  const WorkerCommand();
}

/// A message for the processor.
final class WorkerMessage extends WorkerCommand {
  /// Creates the command.
  const WorkerMessage(this.message);

  /// The message.
  final Object? message;
}

/// The results have been received.
final class WorkerAcknowledge extends WorkerCommand {
  /// Creates the command.
  const WorkerAcknowledge();
}

/// End, after the frame in work and the messages before this.
final class WorkerCancel extends WorkerCommand {
  /// Creates the command.
  const WorkerCancel();
}

/// Runs a processor: the entry point of an isolate, which ends with it.
void runWorker<R extends Object>(WorkerStart<R> start) {
  final worker = _Worker(start);
  runZonedGuarded(() async {
    await worker.run();
    Isolate.exit();
  }, worker.sendError);
}

final class _Worker<R extends Object> {
  _Worker(this._start) : _attachment = _Attachment(_start.task) {
    _wakes.handler = (_) => _wake();
    _commands.handler = _handle;
  }

  final WorkerStart<R> _start;
  final _Attachment _attachment;
  final RawReceivePort _wakes = RawReceivePort();
  final RawReceivePort _commands = RawReceivePort();
  final Queue<Object?> _messages = Queue();
  late final _Outbox<R> _outbox = _Outbox(_start.owner, _attachment.task);
  late final ZxFrameProcessor<R> _processor;

  /// Completes when there may be something to do.
  Completer<void>? _idle;
  bool _cancelled = false;

  Future<void> run() async {
    final token = _start.token;
    if (token != null) {
      BackgroundIsolateBinaryMessenger.ensureInitialized(token);
    }
    // Its end is the end of this one.
    Isolate(_start.ownerIsolate).addOnExitListener(_commands.sendPort);
    _start.owner.send(WorkerReady(_commands.sendPort));
    try {
      _processor = _start.create();
      await _processor.start();
    } on Object catch (error, stackTrace) {
      _sendFailure(error, stackTrace);
      return;
    }
    if (_attachment.attach(_wakes.sendPort.nativePort)) {
      _start.owner.send(const WorkerStarted());
    } else {
      _cancelled = true;
    }
    await _work();
    try {
      await _processor.stop();
    } on Object catch (error, stackTrace) {
      sendError(error, stackTrace);
    }
    await _outbox.flush();
  }

  void _handle(Object? command) {
    switch (command as WorkerCommand?) {
      case WorkerMessage(:final message):
        _messages.add(message);
      case WorkerAcknowledge():
        _outbox.acknowledge();
      case WorkerCancel() || null:
        _cancelled = true;
    }
    _wake();
  }

  void _wake() {
    _idle?.complete();
    _idle = null;
  }

  Future<void> _work() async {
    while (true) {
      if (_messages.isNotEmpty) {
        _receive(_messages.removeFirst());
        continue;
      }
      if (_cancelled) {
        return;
      }
      if (await _process()) {
        // Lets in what has been sent meanwhile: it comes before the next frame.
        await Future<void>(() {});
      } else {
        await (_idle = Completer<void>()).future;
      }
    }
  }

  void _receive(Object? message) {
    try {
      _processor.receive(message);
    } on Object catch (error, stackTrace) {
      sendError(error, stackTrace);
    }
  }

  /// Sends an error that is not of a frame, as one that nobody caught.
  void sendError(Object error, StackTrace stackTrace) =>
      _outbox.add(WorkerResult.error(null, error, stackTrace));

  /// Processes the frame that waits, if there is one.
  Future<bool> _process() async {
    final pointer = zxc_task_take_frame(_attachment.task);
    if (pointer == nullptr) {
      return false;
    }
    final sequence = pointer.ref.sequence;
    final frame = NativeFrame.borrowed(pointer);
    var failed = false;
    try {
      final value = await _processor.process(frame);
      if (value != null) {
        _outbox.add(WorkerResult.value(sequence, value));
      }
    } on Object catch (error, stackTrace) {
      failed = true;
      _outbox.add(WorkerResult.error(sequence, error, stackTrace));
    } finally {
      frame.end();
      zxc_task_finish_frame(_attachment.task, failed);
    }
    return true;
  }

  void _sendFailure(Object error, StackTrace stackTrace) => _send(
    _start.owner,
    WorkerFailure(error, stackTrace),
    otherwise: (_) {
      final remote = RemoteError('$error', '$stackTrace');
      return WorkerFailure(remote, remote.stackTrace);
    },
  );
}

/// The task, of which the isolate lets go however it ends.
final class _Attachment implements Finalizable {
  _Attachment(int address) : task = Pointer.fromAddress(address) {
    // First: nothing is left behind wherever the isolate is killed.
    _finalizer.attach(this, task.cast());
  }

  static final NativeFinalizer _finalizer = NativeFinalizer(
    addresses.zxc_task_detach.cast(),
  );

  final Pointer<zxc_task> task;

  /// Takes frames, unless the task was cancelled.
  bool attach(int port) => zxc_task_attach(task, port);
}

/// Sends [message], or what is there [otherwise] if it cannot be sent.
void _send(
  SendPort port,
  Object message, {
  required Object Function(Object error) otherwise,
}) {
  try {
    port.send(message);
  } on Object catch (error) {
    port.send(otherwise(error));
  }
}

/// Results on their way to the owner.
final class _Outbox<R extends Object> {
  _Outbox(this._owner, this._task) {
    _copies.handler = _keep;
  }

  static const _capacity = 8;

  final SendPort _owner;
  final Pointer<zxc_task> _task;

  /// Gets copies of the results that wait: the processor may change its own.
  final RawReceivePort _copies = RawReceivePort();
  final Queue<WorkerResult<R>> _waiting = Queue();

  /// How many are on their way to [_copies].
  int _beingCopied = 0;

  /// Whether the owner has not acknowledged the last ones.
  bool _sent = false;

  /// Completes when nothing is being copied.
  Completer<void>? _copied;

  void add(WorkerResult<R> item) {
    if (_sent || _beingCopied > 0) {
      _beingCopied++;
      _send(_copies.sendPort, item, otherwise: (error) => _inText(item, error));
    } else {
      _sent = true;
      _send(
        _owner,
        WorkerResults([item]),
        otherwise: (error) => WorkerResults([_inText(item, error)]),
      );
    }
  }

  void acknowledge() {
    _sent = false;
    _sendWaiting();
  }

  /// Sends what is there.
  Future<void> flush() async {
    if (_beingCopied > 0) {
      await (_copied = Completer<void>()).future;
    }
    _sendWaiting();
  }

  void _keep(Object? copy) {
    _beingCopied--;
    _waiting.add(copy! as WorkerResult<R>);
    if (_waiting.length > _capacity) {
      _waiting.removeFirst();
      zxc_task_add_lost(_task);
    }
    if (!_sent) {
      _sendWaiting();
    }
    if (_beingCopied == 0) {
      _copied?.complete();
      _copied = null;
    }
  }

  void _sendWaiting() {
    if (_waiting.isNotEmpty) {
      _sent = true;
      _owner.send(WorkerResults(_waiting.toList()));
      _waiting.clear();
    }
  }

  /// An error that says what [item] does, which cannot be sent for [reason].
  WorkerResult<R> _inText(WorkerResult<R> item, Object reason) {
    final error = RemoteError(
      '${item.error ?? reason}',
      '${item.stackTrace ?? StackTrace.empty}',
    );
    return WorkerResult.error(item.sequence, error, error.stackTrace);
  }
}
