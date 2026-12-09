import 'dart:async';
import 'dart:isolate';

import 'package:flutter/services.dart';

import '../frames/frame_processor.dart';
import 'bindings.g.dart';
import 'task_native.dart';
import 'task_worker.dart';

/// A task that a processor in an isolate runs, as the isolate of the app sees
/// it.
final class IsolateTask<R extends Object> extends NativeTask<R> {
  /// Starts an isolate, in which [create] is called.
  IsolateTask(
    super.core,
    ZxFrameProcessor<R> Function() create,
    super.maxRate,
  ) {
    _port.handler = _handle;
    unawaited(_start(create));
  }

  static const _patience = Duration(seconds: 5);

  final RawReceivePort _port = RawReceivePort();

  Isolate? _isolate;
  Timer? _timer;

  /// The worker, when it takes commands, and what is to be sent to it then.
  SendPort? _worker;
  final List<WorkerCommand> _waiting = [];

  /// How many commands are on their way to [_port].
  int _beingCopied = 0;

  /// Why the worker could not start.
  (Object, StackTrace)? _failure;

  Future<void> _start(ZxFrameProcessor<R> Function() create) async {
    zxc_task_expect_isolate(pointer);
    try {
      _isolate = await Isolate.spawn(
        runWorker<R>,
        WorkerStart(
          task: pointer.address,
          owner: _port.sendPort,
          ownerIsolate: Isolate.current.controlPort,
          token: ServicesBinding.rootIsolateToken,
          create: create,
        ),
        errorsAreFatal: false,
        onExit: _port.sendPort,
        debugName: 'ZxFrameProcessor<$R>',
      );
    } on Object catch (error, stackTrace) {
      zxc_task_detach(pointer);
      end(error, stackTrace);
      return;
    }
    if (cancelled && _timer == null) {
      _kill();
    }
  }

  void _handle(Object? message) {
    switch (message) {
      case final WorkerReady ready:
        _worker = ready.commands;
        _waiting
          ..forEach(ready.commands.send)
          ..clear();
      case final WorkerCommand command:
        _beingCopied--;
        _deliver(command);
      case WorkerStarted():
        start();
      case final WorkerResults<R> results:
        results.items.forEach(_emit);
        _worker?.send(const WorkerAcknowledge());
      case WorkerFailure(:final error, :final stackTrace):
        _failure = (error, stackTrace);
      case null:
        _exited();
    }
  }

  void _emit(WorkerResult<R> item) {
    final sequence = item.sequence;
    if (sequence != null && sequence < since) {
      return;
    }
    final value = item.value;
    if (value != null) {
      emit(value);
    } else {
      emitError(item.error!, item.stackTrace);
    }
  }

  void _exited() {
    // It may have been killed before it set up anything that lets go.
    zxc_task_detach(pointer);
    if (_failure case (final error, final stackTrace)?) {
      end(error, stackTrace);
    } else if (cancelled) {
      end();
    } else {
      // Killed from outside: a hot restart kills every isolate but the app's
      // while the app's still runs. Not an error of the app, so only those
      // who wait for `done` are told.
      done.ignore();
      end(StateError('The isolate of the processor has ended.'));
    }
  }

  @override
  void end([Object? error, StackTrace? stackTrace]) {
    _timer?.cancel();
    _port.close();
    super.end(error, stackTrace);
  }

  @override
  void send(Object? message) {
    if (cancelled) {
      return;
    }
    _command(WorkerMessage(message));
  }

  @override
  void onCancel() {
    _command(const WorkerCancel());
    // Of the root zone, for the time in widget tests stands still.
    _timer = Zone.root.createTimer(_patience, _kill);
  }

  /// Sends a command, or throws if that cannot be.
  void _command(WorkerCommand command) {
    if (_worker != null && _beingCopied == 0) {
      _deliver(command);
    } else {
      // A copy as it is now.
      _port.sendPort.send(command);
      _beingCopied++;
    }
  }

  void _deliver(WorkerCommand command) {
    final worker = _worker;
    if (worker != null) {
      worker.send(command);
    } else {
      _waiting.add(command);
    }
  }

  void _kill() {
    _timer = null;
    _isolate?.kill(priority: Isolate.immediate);
  }
}
