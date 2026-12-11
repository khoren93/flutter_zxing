import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/db/database.dart';
import '../data/history.dart';
import '../data/library.dart';
import '../platform/home_widgets.dart';
import 'code_labels.dart';

/// Draws a code as a PNG for the widgets, as the app draws it; `null` for
/// one that cannot be drawn.
typedef CodePicture = Future<Uint8List?> Function(CodeRow row);

/// Keeps the home-screen widgets in step with the app: My codes, the
/// newest entries of History, the lock ([setLocked]) and the language
/// ([setLabels]) go into one [WidgetSnapshot], which [HomeWidgets] turns
/// into what its system reads. How much it reads and draws is what the
/// widgets need ([HomeWidgets.needs]).
///
/// While History is locked the snapshot holds no History, as the rule of
/// SystemSurfacesHost says; My codes stay.
class WidgetFeed {
  WidgetFeed({
    required LibraryRepository library,
    required this._history,
    required this._widgets,
    required this._picture,
    required this._labels,
    this.delay = const Duration(milliseconds: 400),
  }) {
    _subscriptions.add(
      library.watchMyCodes().listen((List<(MyCodeRow, CodeRow)> mine) {
        _mine = mine;
        _schedule();
      }),
    );
    if (_widgets.needs.recent > 0) {
      _subscriptions.add(_history.watchChanges().listen((_) => _schedule()));
    }
  }

  final HistoryRepository _history;
  final HomeWidgets _widgets;
  final CodePicture _picture;
  CodeLabels _labels;

  /// How long changes gather before the widgets get them: a batch scan
  /// changes History many times.
  final Duration delay;

  final List<StreamSubscription<Object?>> _subscriptions =
      <StreamSubscription<Object?>>[];

  /// My codes as last read; `null` until read, so nothing goes out before.
  List<(MyCodeRow, CodeRow)>? _mine;

  /// Whether History is locked; `null` until told, so nothing goes out
  /// before.
  bool? _locked;

  Timer? _soon;
  bool _sending = false;
  bool _again = false;
  bool _disposed = false;

  /// Pictures drawn before, by code and version, so a change elsewhere
  /// does not draw every code again.
  final Map<String, Uint8List?> _images = <String, Uint8List?>{};

  /// Follows the History lock. Turning it on sends at once, so Recent
  /// empties without waiting for [delay].
  void setLocked(bool locked) {
    if (locked == _locked) {
      return;
    }
    _locked = locked;
    _schedule(now: locked);
  }

  /// Names kinds and formats in the language of [labels] from now on.
  void setLabels(CodeLabels labels) {
    if (labels == _labels) {
      return;
    }
    _labels = labels;
    _schedule();
  }

  /// Sends once changes settle.
  void _schedule({bool now = false}) {
    if (_disposed) {
      return;
    }
    _soon?.cancel();
    _soon = Timer(now ? Duration.zero : delay, () => unawaited(_send()));
  }

  /// One send at a time, the last state last: a slow send made before the
  /// lock was turned on never lands after the one that withholds History.
  Future<void> _send() async {
    if (_sending) {
      _again = true;
      return;
    }
    _sending = true;
    try {
      do {
        _again = false;
        final WidgetSnapshot? snapshot = await _snapshot();
        if (snapshot == null || _disposed) {
          return;
        }
        // The lock turned on while it was drawn: History must not go out.
        if (snapshot.historyLocked != _locked) {
          _again = true;
          continue;
        }
        await _widgets.update(snapshot);
      } while (_again && !_disposed);
    } finally {
      _sending = false;
    }
  }

  Future<WidgetSnapshot?> _snapshot() async {
    final bool? locked = _locked;
    final List<(MyCodeRow, CodeRow)>? all = _mine;
    if (locked == null || all == null) {
      return null;
    }
    final WidgetNeeds needs = _widgets.needs;
    final List<HistoryEntry> entries = locked || needs.recent == 0
        ? const <HistoryEntry>[]
        : await _history.entries(const HistoryFilter(), limit: needs.recent);
    final List<CodeRow> mine = <CodeRow>[
      for (final (MyCodeRow _, CodeRow row) in all.take(
        needs.mine ?? all.length,
      ))
        row,
    ];
    final Set<String> used = <String>{};
    final int drawn = needs.drawn ?? mine.length;
    final List<WidgetCode> mineCodes = <WidgetCode>[
      for (int i = 0; i < mine.length; i++)
        await _code(mine[i], used: used, drawn: i < drawn),
    ];
    final List<WidgetCode> recent = <WidgetCode>[
      for (final HistoryEntry entry in entries)
        await _code(entry.code, used: used, repeats: entry.repeats, time: true),
    ];
    _images.removeWhere((String key, _) => !used.contains(key));
    return WidgetSnapshot(
      mine: mineCodes,
      recent: recent,
      historyLocked: locked,
    );
  }

  Future<WidgetCode> _code(
    CodeRow row, {
    required Set<String> used,
    bool drawn = true,
    int repeats = 1,
    bool time = false,
  }) async {
    Uint8List? image;
    if (drawn) {
      final String key = '${row.id}@${row.updatedAt.millisecondsSinceEpoch}';
      used.add(key);
      image = _images.containsKey(key)
          ? _images[key]
          : _images[key] = await _draw(row);
    }
    final String title = row.title.trim();
    final String kind = _labels.kind(row.kind);
    return WidgetCode(
      id: row.id,
      title: title.isNotEmpty ? title : _labels.format(row.format),
      subtitle: repeats > 1 ? '$kind ×$repeats' : kind,
      kind: row.kind,
      format: row.format,
      text: row.payload,
      image: image,
      time: time ? row.createdAt : null,
    );
  }

  Future<Uint8List?> _draw(CodeRow row) async {
    try {
      return await _picture(row);
    } on Object catch (error) {
      // A code the writer refuses shows without its picture.
      debugPrint('Widget picture of ${row.id}: $error');
      return null;
    }
  }

  /// Stops following the app; the widgets keep what they have.
  void dispose() {
    _disposed = true;
    _soon?.cancel();
    for (final StreamSubscription<Object?> s in _subscriptions) {
      unawaited(s.cancel());
    }
  }
}
