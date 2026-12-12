import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../db/database.dart';
import 'sync_format.dart';
import 'sync_store.dart';

/// What a device remembers between syncs. It belongs to one account at one
/// place: signing in to another starts again from nothing.
@immutable
final class SyncJournal {
  const SyncJournal({
    this.mark,
    this.cursors = const <String, int>{},
    this.seq = 0,
    this.sinceFull = 0,
    this.recent = const <String>{},
    this.floor,
  });

  /// The clock floor this device reached ([AppDatabase.clockFloor]): kept,
  /// so that after a restart an edit made here still comes after what other
  /// devices sent, even from a clock that runs ahead.
  final DateTime? floor;

  /// Rows changed at or after it are sent next time; `null` before the
  /// first sync, which sends everything.
  final DateTime? mark;

  /// The last file applied from each other device, by its id.
  final Map<String, int> cursors;

  /// The number of the last file this device wrote.
  final int seq;

  /// How many files of changes this device wrote since its last snapshot.
  final int sinceFull;

  /// The rows at or after [mark] that other devices already have, as
  /// `table:key@updatedAt`: the next sync does not send them again.
  final Set<String> recent;

  Map<String, Object?> toJson() => <String, Object?>{
    if (mark case final DateTime m) 'mark': m.millisecondsSinceEpoch,
    'cursors': cursors,
    'seq': seq,
    'sinceFull': sinceFull,
    'recent': recent.toList(),
    if (floor case final DateTime f) 'floor': f.millisecondsSinceEpoch,
  };

  static SyncJournal fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      return const SyncJournal();
    }
    return SyncJournal(
      mark: switch (json['mark']) {
        final int ms => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true),
        _ => null,
      },
      cursors: <String, int>{
        if (json['cursors'] case final Map<String, Object?> c)
          for (final MapEntry<String, Object?> e in c.entries)
            if (e.value case final int seq) e.key: seq,
      },
      seq: switch (json['seq']) {
        final int s => s,
        _ => 0,
      },
      sinceFull: switch (json['sinceFull']) {
        final int s => s,
        _ => 0,
      },
      recent: <String>{
        if (json['recent'] case final List<Object?> r) ...r.whereType<String>(),
      },
      floor: switch (json['floor']) {
        final int ms => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true),
        _ => null,
      },
    );
  }
}

/// A device that writes to the same storage, as its files tell.
@immutable
final class SyncPeer {
  const SyncPeer({
    required this.id,
    required this.platform,
    this.at,
    this.self = false,
  });

  final String id;

  /// `ios`, `android`, `macos`, `windows`, `linux` or `web`.
  final String platform;

  /// When it last wrote a file; for this device, when it last synced.
  final DateTime? at;

  /// This device.
  final bool self;

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'platform': platform,
    if (at case final DateTime t) 'at': t.millisecondsSinceEpoch,
    if (self) 'self': true,
  };

  static SyncPeer? fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      return null;
    }
    final Object? id = json['id'];
    final Object? platform = json['platform'];
    if (id is! String || platform is! String) {
      return null;
    }
    return SyncPeer(
      id: id,
      platform: platform,
      at: switch (json['at']) {
        final int ms => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true),
        _ => null,
      },
      self: json['self'] == true,
    );
  }
}

/// What one sync did.
@immutable
final class SyncOutcome {
  const SyncOutcome({
    required this.journal,
    required this.sent,
    required this.received,
    required this.peers,
    required this.codes,
  });

  /// To keep for the next sync.
  final SyncJournal journal;

  /// Rows written to the storage.
  final int sent;

  /// Rows from other devices that changed this one.
  final int received;

  /// The devices that write to the storage, this one first.
  final List<SyncPeer> peers;

  /// Codes in History after the sync.
  final int codes;
}

/// What [SyncEngine.exchange] did in its transaction.
@immutable
final class SyncExchange {
  const SyncExchange({
    required this.rows,
    required this.mark,
    required this.received,
    required this.recent,
  });

  /// The rows to send.
  final SyncRows rows;

  /// The next [SyncJournal.mark].
  final DateTime mark;

  /// Rows from other devices that changed this one.
  final int received;

  /// The next [SyncJournal.recent], once [rows] are sent.
  final Set<String> recent;
}

/// A synced table: its name in the files, the drift table, how a row is
/// read back from JSON, and its key as (JSON field, SQL column) pairs.
final class _Table {
  const _Table(this.name, this.info, this.decode, this.keys);

  final String name;
  final TableInfo<Table, dynamic> info;

  /// The row as a companion with every column present, so an upsert also
  /// clears the columns that are `null` in it.
  final Insertable<Object?> Function(Map<String, dynamic> json) decode;
  final List<(String, String)> keys;

  String keyOf(Map<String, Object?> row) =>
      <Object?>[for (final (String field, _) in keys) row[field]].join('|');

  Expression<bool> whereKey(Map<String, Object?> row) {
    Expression<bool>? where;
    for (final (String field, String column) in keys) {
      final Expression<bool> part =
          (info.columnsByName[column]! as GeneratedColumn<String>).equals(
            row[field]! as String,
          );
      where = where == null ? part : where & part;
    }
    return where!;
  }

  GeneratedColumn<int> get updatedAt =>
      info.columnsByName['updated_at']! as GeneratedColumn<int>;
}

/// Times as epoch milliseconds in UTC and bytes as base64: the JSON of
/// [SyncChangeset] rows.
class _SyncSerializer extends ValueSerializer {
  const _SyncSerializer();

  @override
  T fromJson<T>(dynamic json) {
    if (json == null) {
      return null as T;
    }
    final List<T> type = <T>[];
    if (type is List<DateTime?>) {
      return DateTime.fromMillisecondsSinceEpoch(json as int, isUtc: true) as T;
    }
    if (type is List<Uint8List?>) {
      return base64Decode(json as String) as T;
    }
    if (type is List<double?>) {
      return (json as num).toDouble() as T;
    }
    return json as T;
  }

  @override
  dynamic toJson<T>(T value) => switch (value) {
    final DateTime t => t.toUtc().millisecondsSinceEpoch,
    final Uint8List b => base64Encode(b),
    _ => value,
  };
}

const ValueSerializer _serializer = _SyncSerializer();

/// Whether [incoming] replaces [local]: last writer wins by `updatedAt`.
/// A deletion is a row with `deletedAt` set, so it beats an older edit and
/// loses to a newer one. On the same millisecond the deletion wins, then
/// the greater content, so every device picks the same row.
@visibleForTesting
bool incomingWins(Map<String, Object?> incoming, Map<String, Object?>? local) {
  if (local == null) {
    return true;
  }
  final int a = incoming['updatedAt']! as int;
  final int b = local['updatedAt']! as int;
  if (a != b) {
    return a > b;
  }
  final bool aDeleted = incoming['deletedAt'] != null;
  final bool bDeleted = local['deletedAt'] != null;
  if (aDeleted != bDeleted) {
    return aDeleted;
  }
  return _canonical(incoming).compareTo(_canonical(local)) > 0;
}

String _canonical(Map<String, Object?> row) => jsonEncode(<String, Object?>{
  for (final String k in row.keys.toList()..sort()) k: row[k],
});

/// Merges this device's synced rows with other devices' through a
/// [SyncStore], with no server in between.
///
/// Each device writes its own numbered files and reads the others':
/// a file holds the rows changed since the device's previous file, and now
/// and then a snapshot of every row, after which the device deletes its
/// older files. Rows merge one by one, last writer wins by `updatedAt`
/// ([incomingWins]); rows are never erased, so a deletion travels as a row
/// with `deletedAt` set. Applying is idempotent and the order of files does
/// not matter, so a file read twice or late does no harm.
class SyncEngine {
  SyncEngine(
    this._db, {
    required this.device,
    required this.platform,
    this.compactAfter = 16,
    this.margin = const Duration(seconds: 10),
    this.aheadLimit = const Duration(days: 1),
    this.keepPictures = true,
  }) : _tables = <_Table>[
         // Parents first, though foreign keys wait for the end anyway.
         _Table('folders', _db.folders, _folderOf, _id),
         _Table(
           'tags',
           _db.tags,
           (Map<String, dynamic> j) =>
               TagRow.fromJson(j, serializer: _serializer).toCompanion(false),
           _id,
         ),
         _Table(
           'codes',
           _db.codes,
           (Map<String, dynamic> j) => _codeOf(j, keepPictures: keepPictures),
           _id,
         ),
         _Table(
           'codeTags',
           _db.codeTags,
           (Map<String, dynamic> j) => CodeTagRow.fromJson(
             j,
             serializer: _serializer,
           ).toCompanion(false),
           <(String, String)>[('codeId', 'code_id'), ('tagId', 'tag_id')],
         ),
         _Table(
           'stylePresets',
           _db.stylePresets,
           (Map<String, dynamic> j) => StylePresetRow.fromJson(
             j,
             serializer: _serializer,
           ).toCompanion(false),
           _id,
         ),
         _Table(
           'myCodes',
           _db.myCodes,
           (Map<String, dynamic> j) => MyCodeRow.fromJson(
             j,
             serializer: _serializer,
           ).toCompanion(false),
           _id,
         ),
         _Table(
           'checkIns',
           _db.checkIns,
           (Map<String, dynamic> j) => CheckInRow.fromJson(
             j,
             serializer: _serializer,
           ).toCompanion(false),
           _id,
         ),
       ];

  static const List<(String, String)> _id = <(String, String)>[('id', 'id')];

  final AppDatabase _db;
  final List<_Table> _tables;

  /// This device's id.
  final String device;

  /// This device's kind of system, written into file names.
  final String platform;

  /// After this many files of changes, the next file is a snapshot and the
  /// older files go.
  final int compactAfter;

  /// How far back the next sync looks again, for an edit that took its
  /// time just before a sync and was written just after it.
  final Duration margin;

  /// A device whose clock runs further ahead than this does not move this
  /// device's clock.
  final Duration aheadLimit;

  /// Whether this device keeps pictures of the codes (Settings › Privacy).
  /// A device that keeps none neither takes them from others nor sends
  /// any: its codes go out without the field, which leaves the pictures
  /// other devices have as they are.
  final bool keepPictures;

  /// [json] of a folder as a companion. A folder without a `batch` field
  /// (from a version before saved batches were marked) leaves the mark
  /// here as it is; a new one is an ordinary folder.
  static Insertable<FolderRow> _folderOf(Map<String, dynamic> json) {
    if (json.containsKey('batch')) {
      return FolderRow.fromJson(
        json,
        serializer: _serializer,
      ).toCompanion(false);
    }
    return FolderRow.fromJson(
      <String, dynamic>{...json, 'batch': false},
      serializer: _serializer,
    ).toCompanion(false).copyWith(batch: const Value<bool>.absent());
  }

  /// [json] of a code as a companion. A code without a `picture` field
  /// (from a device that keeps none, or from a version before pictures)
  /// leaves the picture here as it is; one without `details` (from a
  /// version before they were kept) leaves the engine's details as they
  /// are.
  static Insertable<CodeRow> _codeOf(
    Map<String, dynamic> json, {
    required bool keepPictures,
  }) {
    CodesCompanion code = CodeRow.fromJson(
      json,
      serializer: _serializer,
    ).toCompanion(false);
    if (!json.containsKey('details')) {
      code = code.copyWith(details: const Value<String?>.absent());
    }
    if (!keepPictures) {
      return code.copyWith(picture: const Value<Uint8List?>(null));
    }
    return json.containsKey('picture')
        ? code
        : code.copyWith(picture: const Value<Uint8List?>.absent());
  }

  /// One sync: reads the other devices' new files, merges them in, and
  /// writes this device's changes. Returns the journal to keep; on a throw
  /// the old journal stays, and the next sync repeats the work safely.
  Future<SyncOutcome> run(SyncStore store, SyncJournal journal) async {
    final List<(SyncFile, SyncFileName)> files =
        <(SyncFile, SyncFileName)>[
          for (final SyncFile f in await store.list())
            if (SyncFileName.parse(f.name) case final SyncFileName n) (f, n),
        ]..sort(
          ((SyncFile, SyncFileName) a, (SyncFile, SyncFileName) b) =>
              a.$2.seq.compareTo(b.$2.seq),
        );

    final Map<String, List<(SyncFile, SyncFileName)>> byDevice =
        <String, List<(SyncFile, SyncFileName)>>{};
    for (final (SyncFile, SyncFileName) f in files) {
      (byDevice[f.$2.device] ??= <(SyncFile, SyncFileName)>[]).add(f);
    }

    final Map<String, int> cursors = <String, int>{...journal.cursors};
    final List<SyncChangeset> incoming = <SyncChangeset>[];
    for (final MapEntry<String, List<(SyncFile, SyncFileName)>> d
        in byDevice.entries) {
      if (d.key == device) {
        continue;
      }
      List<(SyncFile, SyncFileName)> pending = <(SyncFile, SyncFileName)>[
        for (final (SyncFile, SyncFileName) f in d.value)
          if (f.$2.seq > (cursors[d.key] ?? 0)) f,
      ];
      // The newest snapshot stands for everything before it.
      final int full = pending.lastIndexWhere(
        ((SyncFile, SyncFileName) f) => f.$2.full,
      );
      if (full > 0) {
        pending = pending.sublist(full);
      }
      for (final (SyncFile file, SyncFileName name) in pending) {
        final String text;
        try {
          text = await store.read(file);
        } on SyncFileGone {
          // Compacted meanwhile: its snapshot comes next time.
          break;
        }
        final SyncChangeset changes;
        try {
          changes = SyncChangeset.decode(text);
        } on FormatException {
          // A broken file is skipped, not retried forever.
          cursors[d.key] = name.seq;
          continue;
        }
        incoming.add(changes);
        cursors[d.key] = name.seq;
      }
    }

    final int mine = byDevice[device]?.lastOrNull?.$2.seq ?? 0;
    final int seq = math.max(journal.seq, mine) + 1;
    final bool full =
        journal.mark == null || journal.sinceFull + 1 >= compactAfter;
    final SyncExchange ex = await exchange(
      incoming,
      mark: journal.mark,
      full: full,
      known: journal.recent,
    );

    final int sent = ex.rows.values.fold(
      0,
      (int n, List<Map<String, Object?>> rows) => n + rows.length,
    );
    bool wrote = false;
    if (sent > 0) {
      final SyncChangeset out = SyncChangeset(
        device: device,
        platform: platform,
        seq: seq,
        full: full,
        at: _db.now(),
        rows: ex.rows,
      );
      await store.write(out.fileName.name, out.encode());
      wrote = true;
      if (full) {
        for (final (SyncFile file, SyncFileName name)
            in byDevice[device] ?? const <(SyncFile, SyncFileName)>[]) {
          if (name.seq < seq) {
            try {
              await store.remove(file);
            } on Object {
              // Left for the next snapshot to remove.
            }
          }
        }
      }
    }

    final DateTime now = _db.now();
    return SyncOutcome(
      journal: SyncJournal(
        mark: ex.mark,
        cursors: cursors,
        seq: wrote ? seq : journal.seq,
        sinceFull: !wrote
            ? journal.sinceFull
            : full
            ? 0
            : journal.sinceFull + 1,
        recent: ex.recent,
        floor: _db.clockFloor ?? journal.floor,
      ),
      sent: sent,
      received: ex.received,
      peers: <SyncPeer>[
        SyncPeer(id: device, platform: platform, at: now, self: true),
        for (final MapEntry<String, List<(SyncFile, SyncFileName)>> d
            in byDevice.entries)
          if (d.key != device)
            SyncPeer(
              id: d.key,
              platform: d.value.last.$2.platform,
              at: d.value
                  .map(((SyncFile, SyncFileName) f) => f.$1.modified)
                  .whereType<DateTime>()
                  .fold<DateTime?>(
                    null,
                    (DateTime? a, DateTime b) =>
                        a == null || b.isAfter(a) ? b : a,
                  ),
            ),
      ],
      codes: await _codes(),
    );
  }

  Future<int> _codes() async {
    final QueryRow row = await _db
        .customSelect(
          'SELECT COUNT(*) AS n FROM codes WHERE deleted_at IS NULL',
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{_db.codes},
        )
        .getSingle();
    return row.read<int>('n');
  }

  /// In one transaction: merges [incoming] into the database, then takes
  /// the rows to send: those changed at or after [mark] (every row when
  /// [full] or before the first sync), but not the ones just taken from
  /// other devices nor those in [known]. Throws [SyncException] with [SyncProblem.incomplete],
  /// changing nothing, when a row points at a row no file brought.
  Future<SyncExchange> exchange(
    List<SyncChangeset> incoming, {
    required DateTime? mark,
    bool full = false,
    Set<String> known = const <String>{},
  }) => _db.transaction(() async {
    // Taken before the clock moves, and a little early: see [margin].
    final DateTime next = _db.now().subtract(margin);
    await _db.customStatement('PRAGMA defer_foreign_keys = ON');

    // The newest version of each row among the files.
    final Map<String, Map<String, Map<String, Object?>>> rows =
        <String, Map<String, Map<String, Object?>>>{};
    int newest = 0;
    for (final SyncChangeset changes in incoming) {
      for (final _Table t in _tables) {
        final Map<String, Map<String, Object?>> table = rows[t.name] ??=
            <String, Map<String, Object?>>{};
        for (final Map<String, Object?> row
            in changes.rows[t.name] ?? const <Map<String, Object?>>[]) {
          if (row['updatedAt'] is! int ||
              t.keys.any(((String, String) k) => row[k.$1] is! String)) {
            continue;
          }
          final String key = t.keyOf(row);
          if (incomingWins(row, table[key])) {
            table[key] = row;
          }
          newest = math.max(newest, row['updatedAt']! as int);
        }
      }
    }
    // An edit made here later must win over what came in, even from a
    // device whose clock runs a little ahead.
    final DateTime limit = _db.now().add(aheadLimit);
    if (newest > 0 && newest <= limit.millisecondsSinceEpoch) {
      _db.keepClockPast(
        DateTime.fromMillisecondsSinceEpoch(newest + 1, isUtc: true),
      );
    }

    // Rows other devices have in this very version.
    final Set<String> taken = <String>{...known};
    final List<(String, String)> merged = <(String, String)>[];
    int received = 0;
    for (final _Table t in _tables) {
      for (final Map<String, Object?> row
          in (rows[t.name] ?? const <String, Map<String, Object?>>{}).values) {
        final Map<String, Object?>? local = await _local(t, row);
        if (!incomingWins(row, local)) {
          continue;
        }
        Map<String, Object?> write = row;
        bool fromAfar = true;
        if (t.name == 'tags' && row['deletedAt'] == null) {
          final (String, String)? merge = await _sameName(row);
          if (merge != null) {
            merged.add(merge);
            if (merge.$1 == row['id']) {
              // The other tag keeps the name; this one arrives deleted.
              final int at = _stamp(row);
              write = <String, Object?>{
                ...row,
                'deletedAt': at,
                'updatedAt': at,
              };
              fromAfar = false;
            }
          }
        }
        final Insertable<Object?> decoded;
        try {
          decoded = t.decode(write);
        } on TypeError {
          // A row this version cannot read is skipped.
          continue;
        }
        await _db.into(t.info).insertOnConflictUpdate(decoded);
        received++;
        if (fromAfar) {
          taken.add(_version(t, row));
        }
      }
    }
    for (final (String from, String to) in merged) {
      await _moveTag(from, to);
    }

    final List<QueryRow> broken = await _db
        .customSelect('PRAGMA foreign_key_check')
        .get();
    if (broken.isNotEmpty) {
      throw SyncException(
        SyncProblem.incomplete,
        '${broken.length} rows point at missing rows',
      );
    }

    final SyncRows out = <String, List<Map<String, Object?>>>{};
    for (final _Table t in _tables) {
      final SimpleSelectStatement<Table, dynamic> select = _db.select(t.info);
      if (!full && mark != null) {
        select.where(
          (_) => t.updatedAt.isBiggerOrEqualValue(mark.millisecondsSinceEpoch),
        );
      }
      final List<Map<String, Object?>> changed = <Map<String, Object?>>[
        for (final dynamic row in await select.get())
          if ((row as DataClass).toJson(serializer: _serializer)
              case final Map<String, Object?> json
              when full || !taken.contains(_version(t, json)))
            if (!keepPictures && t.name == 'codes')
              (<String, Object?>{...json}..remove('picture'))
            else
              json,
      ];
      if (changed.isNotEmpty) {
        out[t.name] = changed;
      }
      for (final Map<String, Object?> json in changed) {
        taken.add(_version(t, json));
      }
    }
    // Only versions the next sync would look at again are worth keeping.
    final int from = next.millisecondsSinceEpoch;
    return SyncExchange(
      rows: out,
      mark: next,
      received: received,
      recent: <String>{
        for (final String v in taken)
          if (int.parse(v.substring(v.lastIndexOf('@') + 1)) >= from) v,
      },
    );
  });

  static String _version(_Table t, Map<String, Object?> row) =>
      '${t.name}:${t.keyOf(row)}@${row['updatedAt']}';

  Future<Map<String, Object?>?> _local(
    _Table t,
    Map<String, Object?> row,
  ) async {
    final dynamic found = await (_db.select(
      t.info,
    )..where((_) => t.whereKey(row))).getSingleOrNull();
    return (found as DataClass?)?.toJson(serializer: _serializer);
  }

  /// A time for a change this merge makes to [row]: now, and after the
  /// row's own time, so the change wins everywhere.
  int _stamp(Map<String, Object?> row) => math.max(
    _db.now().millisecondsSinceEpoch,
    (row['updatedAt']! as int) + 1,
  );

  /// Two devices each made a tag of the same name, and a name is unique
  /// among live tags: the tag with the smaller id keeps it on every device.
  /// Returns (the tag that goes, the tag that stays) when [row] meets one,
  /// after deleting the local tag that goes.
  Future<(String, String)?> _sameName(Map<String, Object?> row) async {
    final String id = row['id']! as String;
    final TagRow? other =
        await (_db.select(_db.tags)..where(
              ($TagsTable t) =>
                  t.deletedAt.isNull() &
                  t.id.equals(id).not() &
                  t.name.collate(Collate.noCase).equals(row['name']! as String),
            ))
            .getSingleOrNull();
    if (other == null) {
      return null;
    }
    if (other.id.compareTo(id) < 0) {
      return (id, other.id);
    }
    final DateTime at = DateTime.fromMillisecondsSinceEpoch(
      _stamp(<String, Object?>{
        'updatedAt': other.updatedAt.millisecondsSinceEpoch,
      }),
      isUtc: true,
    );
    await (_db.update(
      _db.tags,
    )..where(($TagsTable t) => t.id.equals(other.id))).write(
      TagsCompanion(
        deletedAt: Value<DateTime?>(at),
        updatedAt: Value<DateTime>(at),
      ),
    );
    return (other.id, id);
  }

  /// Puts the codes of tag [from] under tag [to].
  Future<void> _moveTag(String from, String to) async {
    final List<CodeTagRow> links =
        await (_db.select(_db.codeTags)..where(
              ($CodeTagsTable l) => l.tagId.equals(from) & l.deletedAt.isNull(),
            ))
            .get();
    for (final CodeTagRow link in links) {
      final DateTime at = DateTime.fromMillisecondsSinceEpoch(
        _stamp(<String, Object?>{
          'updatedAt': link.updatedAt.millisecondsSinceEpoch,
        }),
        isUtc: true,
      );
      final CodeTagRow? there =
          await (_db.select(_db.codeTags)..where(
                ($CodeTagsTable l) =>
                    l.codeId.equals(link.codeId) & l.tagId.equals(to),
              ))
              .getSingleOrNull();
      if (there == null) {
        await _db
            .into(_db.codeTags)
            .insert(
              CodeTagsCompanion.insert(
                codeId: link.codeId,
                tagId: to,
                createdAt: link.createdAt,
                updatedAt: at,
              ),
            );
      } else if (there.deletedAt != null) {
        await (_db.update(_db.codeTags)..where(
              ($CodeTagsTable l) =>
                  l.codeId.equals(link.codeId) & l.tagId.equals(to),
            ))
            .write(
              CodeTagsCompanion(
                deletedAt: const Value<DateTime?>(null),
                updatedAt: Value<DateTime>(
                  at.isAfter(there.updatedAt)
                      ? at
                      : there.updatedAt.add(const Duration(milliseconds: 1)),
                ),
              ),
            );
      }
      await (_db.update(_db.codeTags)..where(
            ($CodeTagsTable l) =>
                l.codeId.equals(link.codeId) & l.tagId.equals(from),
          ))
          .write(
            CodeTagsCompanion(
              deletedAt: Value<DateTime?>(at),
              updatedAt: Value<DateTime>(at),
            ),
          );
    }
  }
}
