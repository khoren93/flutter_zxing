import 'dart:async';

import '../data/history.dart';
import '../platform/system_search.dart';

/// How a History entry reads in the system's search: the names of kinds
/// and formats in the app's language.
abstract interface class SearchLabels {
  /// "Link", "Wi‑Fi".
  String kind(String kind);

  /// "QR Code", "EAN-13".
  String format(String format);
}

/// Keeps the system's search (Spotlight) in step with History while the
/// History lock is off: the newest [limit] entries go in, changed ones are
/// indexed again, and deleted ones, here or through sync, come out. When
/// the lock turns on, everything comes out.
///
/// There is no setting of its own: Settings has none on the board, and the
/// lock is the user's way to keep History private.
class HistorySearchIndex {
  HistorySearchIndex({
    required this._history,
    required this._search,
    required this._labels,
    this.delay = const Duration(milliseconds: 500),
    this.limit = 1000,
  });

  final HistoryRepository _history;
  final SystemSearch _search;
  SearchLabels _labels;

  /// How long changes gather before the index follows them: a batch of
  /// scans or an import is one update.
  final Duration delay;

  /// The most entries indexed: the newest.
  final int limit;

  /// `null` until told whether to index.
  bool? _on;

  /// What the index holds, by id; `null` when not known, so the next
  /// update replaces everything.
  Map<String, SearchEntry>? _indexed;

  StreamSubscription<void>? _changes;
  Timer? _timer;

  /// Calls to the system, one after the other, so a late update can never
  /// land after the lock emptied the index.
  Future<void> _queue = Future<void>.value();

  /// Indexes History while [on], and empties the index otherwise; the
  /// first call empties it even when off already, for what an earlier run
  /// may have left.
  Future<void> setOn(bool on) {
    if (on == _on) {
      return _queue;
    }
    _on = on;
    _timer?.cancel();
    _indexed = null;
    if (on) {
      _changes ??= _history.watchChanges().listen((_) => _schedule());
      return _enqueue(_update);
    }
    unawaited(_changes?.cancel());
    _changes = null;
    return _enqueue(_search.removeAll);
  }

  /// Writes the entries in the language of [labels] from now on.
  Future<void> setLabels(SearchLabels labels) {
    _labels = labels;
    _indexed = null;
    return _on == true ? _enqueue(_update) : _queue;
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer(delay, () => unawaited(_enqueue(_update)));
  }

  Future<void> _enqueue(Future<void> Function() step) =>
      _queue = _queue.then((_) => step()).catchError((Object _) {});

  Future<void> _update() async {
    if (_on != true) {
      return;
    }
    final List<HistoryEntry> entries = await _history.entries(
      const HistoryFilter(),
      limit: limit,
    );
    // The lock may have turned on meanwhile: its removal is queued next.
    if (_on != true) {
      return;
    }
    final Map<String, SearchEntry> now = <String, SearchEntry>{
      for (final HistoryEntry e in entries) e.id: searchEntryOf(e, _labels),
    };
    final Map<String, SearchEntry>? before = _indexed;
    if (before == null) {
      await _search.index(now.values.toList(), replace: true);
    } else {
      await _search.remove(<String>[
        for (final String id in before.keys)
          if (!now.containsKey(id)) id,
      ]);
      await _search.index(<SearchEntry>[
        for (final SearchEntry e in now.values)
          if (before[e.id] != e) e,
      ]);
    }
    _indexed = now;
  }

  /// Stops following History; the index stays as it is.
  void dispose() {
    _timer?.cancel();
    unawaited(_changes?.cancel());
    _changes = null;
  }
}

/// Kinds whose text is never put into the system's search, only their
/// name: what they hold is a password, a secret or a person's papers.
const Set<String> privateKinds = <String>{
  'wifi',
  'otp',
  'esim',
  'crypto',
  'wifiDpp',
  'driverLicense',
  'binary',
};

/// [entry] as the system's search shows it: its title, then its kind and
/// format, and what it holds unless that is private ([privateKinds]).
SearchEntry searchEntryOf(HistoryEntry entry, SearchLabels labels) {
  final String kind = entry.code.kind;
  final String format = labels.format(entry.code.format);
  final String text = privateKinds.contains(kind)
      ? ''
      : _cut(entry.code.payload.trim(), 300);
  final String named = entry.code.title.trim();
  final String title = named.isNotEmpty
      ? _cut(named, 120)
      : (text.isNotEmpty ? _cut(text, 120) : format);
  return SearchEntry(
    id: entry.id,
    title: title,
    description: <String>[
      '${labels.kind(kind)} · $format',
      if (text.isNotEmpty && text != title) text,
    ].join('\n'),
    keywords: <String>[...entry.tags, ?entry.folderName],
  );
}

String _cut(String text, int max) =>
    text.length <= max ? text : '${text.substring(0, max - 1)}…';
