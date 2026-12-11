import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/history.dart';

/// The entries of one filter, read a page at a time as the list scrolls
/// to them, so 10 000 codes cost no more than the few on screen.
///
/// Every change to History reads the count and the pages already read
/// again; until they arrive the old ones stay on screen.
class HistoryFeed extends ChangeNotifier {
  HistoryFeed(this._history, this.filter, {this.pageSize = 60}) {
    _changes = _history.watchChanges().listen((_) => unawaited(_refresh()));
    unawaited(_refresh());
  }

  final HistoryRepository _history;

  /// What the feed lists.
  final HistoryFilter filter;

  /// How many entries one read brings.
  final int pageSize;

  late final StreamSubscription<void> _changes;
  final Map<int, List<HistoryEntry>> _pages = <int, List<HistoryEntry>>{};
  final Set<int> _loading = <int>{};
  int? _count;
  int _generation = 0;
  bool _disposed = false;

  /// How many entries there are; `null` until first counted.
  int? get count => _count;

  /// The pages read so far.
  @visibleForTesting
  Iterable<int> get loadedPages => _pages.keys;

  /// The entry at [index], or `null` while its page is being read (the read
  /// starts here).
  HistoryEntry? entryAt(int index) {
    final int page = index ~/ pageSize;
    final List<HistoryEntry>? entries = _pages[page];
    if (entries == null) {
      unawaited(_load(page, _generation));
      return null;
    }
    final int at = index - page * pageSize;
    return at < entries.length ? entries[at] : null;
  }

  /// The entry at [index] if its page is read; starts no read.
  HistoryEntry? peek(int index) {
    final int page = index ~/ pageSize;
    final List<HistoryEntry>? entries = _pages[page];
    final int at = index - page * pageSize;
    return entries != null && at < entries.length ? entries[at] : null;
  }

  Future<void> _load(int page, int generation) async {
    if (!_loading.add(page)) {
      return;
    }
    final List<HistoryEntry> entries = await _history.entries(
      filter,
      offset: page * pageSize,
      limit: pageSize,
    );
    _loading.remove(page);
    if (_disposed) {
      return;
    }
    // A page read before a change is dropped; listeners ask for it again.
    if (generation == _generation) {
      _pages[page] = entries;
    }
    notifyListeners();
  }

  /// Counts again and reads again the pages read; a newer change wins.
  Future<void> _refresh() async {
    final int generation = ++_generation;
    final int count = await _history.countEntries(filter);
    final List<int> pages = _pages.keys.toList();
    final List<List<HistoryEntry>> fresh = await Future.wait(
      <Future<List<HistoryEntry>>>[
        for (final int page in pages)
          _history.entries(filter, offset: page * pageSize, limit: pageSize),
      ],
    );
    if (_disposed || generation != _generation) {
      return;
    }
    _count = count;
    _pages.clear();
    for (int i = 0; i < pages.length; i++) {
      _pages[pages[i]] = fresh[i];
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_changes.cancel());
    super.dispose();
  }
}
