import 'package:zxscanner/platform/home_widgets.dart';
import 'package:zxscanner/platform/system_search.dart';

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

/// Home-screen widgets that keep every snapshot the app sends; they need
/// what Android's do unless told otherwise.
class FakeHomeWidgets implements HomeWidgets {
  FakeHomeWidgets({this.needs = const WidgetNeeds(recent: 4)});

  @override
  final WidgetNeeds needs;

  /// Every snapshot sent, in order.
  final List<WidgetSnapshot> sent = <WidgetSnapshot>[];

  /// The last one sent.
  WidgetSnapshot? get last => sent.isEmpty ? null : sent.last;

  @override
  bool get supported => true;

  @override
  Future<void> update(WidgetSnapshot snapshot) async => sent.add(snapshot);
}
