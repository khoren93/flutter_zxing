import 'package:zxscanner/platform/system_search.dart';
import 'package:zxscanner/platform/system_widgets.dart';

/// A system search that records what the app asks of it.
class FakeSystemSearch implements SystemSearch {
  /// Every call, in order: `index`, `replace`, `remove` or `removeAll`.
  final List<String> calls = <String>[];

  /// What the index holds now, by id.
  final Map<String, SearchEntry> indexed = <String, SearchEntry>{};

  /// The entries of each `index` call.
  final List<List<SearchEntry>> batches = <List<SearchEntry>>[];

  /// The ids of each `remove` call.
  final List<List<String>> removed = <List<String>>[];

  @override
  bool get supported => true;

  @override
  Future<void> index(List<SearchEntry> entries, {bool replace = false}) async {
    calls.add(replace ? 'replace' : 'index');
    if (replace) {
      indexed.clear();
    }
    batches.add(entries);
    for (final SearchEntry e in entries) {
      indexed[e.id] = e;
    }
  }

  @override
  Future<void> remove(List<String> ids) async {
    calls.add('remove');
    removed.add(ids);
    ids.forEach(indexed.remove);
  }

  @override
  Future<void> removeAll() async {
    calls.add('removeAll');
    indexed.clear();
  }
}

/// Widgets that record what the app gives them.
class FakeSystemWidgets implements SystemWidgets {
  /// Every shelf given, in order.
  final List<WidgetShelf> shelves = <WidgetShelf>[];

  /// How many times they were emptied.
  int clears = 0;

  /// What they show now; `null` when empty.
  WidgetShelf? get shown => _shown;
  WidgetShelf? _shown;

  @override
  bool get supported => true;

  @override
  Future<void> update(WidgetShelf shelf) async {
    shelves.add(shelf);
    _shown = shelf;
  }

  @override
  Future<void> clear() async {
    clears++;
    _shown = null;
  }
}
