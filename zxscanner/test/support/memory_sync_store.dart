import 'package:zxscanner/data/sync/sync_format.dart';
import 'package:zxscanner/data/sync/sync_store.dart';

/// A [SyncStore] in memory that several simulated devices share, with its
/// own clock for the files' times.
class MemorySyncStore implements SyncStore {
  MemorySyncStore({DateTime? start})
    : _time = start ?? DateTime.utc(2026, 12, 11, 9);

  final Map<String, (String, DateTime)> files = <String, (String, DateTime)>{};
  DateTime _time;

  /// Makes every call fail with [problem] while set.
  SyncProblem? failing;

  /// Names that read as gone once, as if deleted after the listing.
  final Set<String> vanishing = <String>{};

  int writes = 0;

  void _check() {
    if (failing case final SyncProblem p) {
      throw SyncException(p);
    }
  }

  @override
  Future<List<SyncFile>> list() async {
    _check();
    return <SyncFile>[
      for (final MapEntry<String, (String, DateTime)> f in files.entries)
        SyncFile(id: f.key, name: f.key, modified: f.value.$2),
    ];
  }

  @override
  Future<String> read(SyncFile file) async {
    _check();
    if (vanishing.remove(file.name)) {
      throw SyncFileGone(file.name);
    }
    final (String, DateTime)? f = files[file.id];
    if (f == null) {
      throw SyncFileGone(file.name);
    }
    return f.$1;
  }

  @override
  Future<void> write(String name, String text) async {
    _check();
    writes++;
    _time = _time.add(const Duration(minutes: 1));
    files[name] = (text, _time);
  }

  @override
  Future<void> remove(SyncFile file) async {
    _check();
    files.remove(file.id);
  }
}
