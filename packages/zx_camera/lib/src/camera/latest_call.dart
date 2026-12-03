import 'dart:async';

/// Makes one call at a time: of those that come meanwhile, the last one.
final class LatestCall {
  Future<void> Function()? _next;
  Completer<void> _outcome = Completer();
  bool _busy = false;

  /// Makes [call], now or when the one in work has completed. Completes with
  /// it, or with one that replaces it: before it is made, or before it fails.
  Future<void> make(Future<void> Function() call) {
    _next = call;
    final outcome = _outcome.future;
    if (!_busy) {
      _busy = true;
      unawaited(_makeAll());
    }
    return outcome;
  }

  Future<void> _makeAll() async {
    // Lets in others that are made at once.
    await null;
    for (var call = _next; call != null; call = _next) {
      final outcome = _outcome;
      _next = null;
      _outcome = Completer();
      try {
        await call();
        outcome.complete();
      } on Object catch (error, stackTrace) {
        if (_next == null) {
          outcome.completeError(error, stackTrace);
        } else {
          outcome.complete(_outcome.future);
        }
      }
    }
    _busy = false;
  }
}
