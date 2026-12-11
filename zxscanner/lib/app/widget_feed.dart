import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/db/database.dart';
import '../data/library.dart';
import '../platform/system_widgets.dart';

/// Draws a code of My codes as a PNG for the widgets, as the app draws it;
/// `null` for one that cannot be drawn.
typedef CodePicture = Future<Uint8List?> Function(CodeRow row);

/// Keeps the widgets' data in step with My codes while the History lock is
/// off: the first [count] of My codes, the first [drawn] of them drawn.
/// When the lock turns on, the widgets get nothing and show a way into the
/// app instead.
class WidgetFeed {
  WidgetFeed({
    required this._library,
    required this._widgets,
    required this._picture,
    this.count = 4,
    this.drawn = 2,
  });

  final LibraryRepository _library;
  final SystemWidgets _widgets;
  final CodePicture _picture;

  /// How many of My codes the widgets get.
  final int count;

  /// How many of them are drawn: the small widget shows one, the medium
  /// two.
  final int drawn;

  bool? _on;
  StreamSubscription<List<(MyCodeRow, CodeRow)>>? _mine;

  /// What the widgets were given last, to skip writing the same again.
  List<Object>? _given;

  /// The writes, one after the other, so the lock's clear lands last.
  Future<void> _queue = Future<void>.value();

  /// Feeds the widgets while [on], and empties them otherwise; the first
  /// call empties them even when off already.
  Future<void> setOn(bool on) {
    if (on == _on) {
      return _queue;
    }
    _on = on;
    _given = null;
    if (on) {
      _mine ??= _library.watchMyCodes().listen(
        (List<(MyCodeRow, CodeRow)> rows) =>
            unawaited(_enqueue(() => _feed(rows))),
      );
      return _queue;
    }
    unawaited(_mine?.cancel());
    _mine = null;
    return _enqueue(_widgets.clear);
  }

  Future<void> _enqueue(Future<void> Function() step) =>
      _queue = _queue.then((_) => step()).catchError((Object _) {});

  Future<void> _feed(List<(MyCodeRow, CodeRow)> rows) async {
    if (_on != true) {
      return;
    }
    final List<CodeRow> codes = <CodeRow>[
      for (final (MyCodeRow _, CodeRow code) in rows.take(count)) code,
    ];
    // The same codes as last time, unchanged: nothing to draw again.
    final List<Object> key = <Object>[
      for (final CodeRow c in codes) (c.id, c.updatedAt),
    ];
    if (listEquals(_given, key)) {
      return;
    }
    final List<WidgetCode> mine = <WidgetCode>[];
    for (int i = 0; i < codes.length; i++) {
      final CodeRow c = codes[i];
      mine.add(
        WidgetCode(
          id: c.id,
          title: c.title.trim().isNotEmpty ? c.title.trim() : c.payload,
          kind: c.kind,
          format: c.format,
          text: c.payload,
          picture: i < drawn ? await _draw(c) : null,
        ),
      );
    }
    // The lock may have turned on while the codes were drawn.
    if (_on != true) {
      return;
    }
    await _widgets.update(WidgetShelf(mine));
    _given = key;
  }

  Future<Uint8List?> _draw(CodeRow row) async {
    try {
      return await _picture(row);
    } on Object {
      return null;
    }
  }

  /// Stops following My codes; the widgets keep what they have.
  void dispose() {
    unawaited(_mine?.cancel());
    _mine = null;
  }
}
