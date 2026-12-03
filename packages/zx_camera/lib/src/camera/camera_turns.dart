import 'dart:async';

/// Cameras that take turns: one runs at a time.
abstract interface class TurnTaker {
  /// It may be this one's turn now, or not any more.
  void onTurn();
}

/// Whose turn it is: the one that asked last, when the one before has stopped.
final class CameraTurns {
  CameraTurns._();

  /// Of this app.
  static final CameraTurns instance = CameraTurns._();

  /// The last one is next.
  final List<TurnTaker> _waiting = [];

  /// Those that could not [take], without having asked.
  final Set<TurnTaker> _refused = {};

  TurnTaker? _holder;

  /// Whether it is the turn of [taker].
  bool isNext(TurnTaker taker) => _waiting.isNotEmpty && _waiting.last == taker;

  /// Puts [taker] before the others.
  void ask(TurnTaker taker) {
    _waiting
      ..remove(taker)
      ..add(taker);
    _tell();
  }

  /// Takes [taker] out of the line.
  void leave(TurnTaker taker) {
    _waiting.remove(taker);
    _tell();
  }

  /// Lets [taker] use the camera of the platform, if no other one does.
  bool take(TurnTaker taker) {
    if (_holder != null && _holder != taker) {
      _refused.add(taker);
      return false;
    }
    _holder = taker;
    return true;
  }

  /// Whether [taker] took the camera of the platform, and has not released it.
  bool isHeldBy(TurnTaker taker) => _holder == taker;

  /// [taker] does not use the camera of the platform any more.
  void release(TurnTaker taker) {
    assert(isHeldBy(taker));
    _holder = null;
    _tell();
  }

  /// Not at once: a widget may have called that is being built or disposed of,
  /// and others show the other cameras.
  void _tell() => scheduleMicrotask(() {
    final takers = {..._waiting, ..._refused};
    _refused.clear();
    for (final taker in takers) {
      taker.onTurn();
    }
  });
}
