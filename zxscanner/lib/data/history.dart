import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show immutable, setEquals;

import 'db/database.dart';

/// A code to put into History.
final class NewCode {
  const NewCode({
    required this.origin,
    required this.format,
    this.payload = '',
    this.bytes,
    this.kind = 'text',
    this.title = '',
    this.note,
    this.folderId,
    this.sourceDetail,
    this.latitude,
    this.longitude,
    this.design,
    this.picture,
    this.details,
  });

  final CodeOrigin origin;
  final String format;
  final String payload;
  final Uint8List? bytes;
  final String kind;
  final String title;
  final String? note;
  final String? folderId;
  final String? sourceDetail;
  final double? latitude;
  final double? longitude;
  final String? design;

  /// The picture of the code as scanned (`code_picture.dart`).
  final Uint8List? picture;

  /// What the engine told of the code when it read it (`code_details.dart`).
  final String? details;
}

/// Which codes of History to show.
@immutable
final class HistoryFilter {
  const HistoryFilter({
    this.query = '',
    this.folderId,
    this.tagId,
    this.favouritesOnly = false,
    this.origins,
    this.kinds,
    this.since,
    this.before,
    this.withNote = false,
    this.batches = false,
  });

  /// Words to find in the title, the payload, the note and the tags; every
  /// word must be found.
  final String query;

  /// Only codes in this folder.
  final String? folderId;

  /// Only codes with this tag.
  final String? tagId;

  /// Only favourites.
  final bool favouritesOnly;

  /// Only codes from these origins, such as [CodeOrigin.created].
  final Set<CodeOrigin>? origins;

  /// Only codes of these kinds, such as `url` and `wifi`.
  final Set<String>? kinds;

  /// Only codes added at this moment or later.
  final DateTime? since;

  /// Only codes added before this moment.
  final DateTime? before;

  /// Only codes with a note.
  final bool withNote;

  /// The codes of each saved batch as one entry of [HistoryRepository.entries]
  /// (the History list with nothing narrowing it).
  final bool batches;

  /// The words of [query], every one of which must be found.
  List<String> get words => query
      .trim()
      .split(RegExp(r'\s+'))
      .where((String w) => w.isNotEmpty)
      .toList();

  @override
  bool operator ==(Object other) =>
      other is HistoryFilter &&
      other.query == query &&
      other.folderId == folderId &&
      other.tagId == tagId &&
      other.favouritesOnly == favouritesOnly &&
      setEquals(other.origins, origins) &&
      setEquals(other.kinds, kinds) &&
      other.since == since &&
      other.before == before &&
      other.withNote == withNote &&
      other.batches == batches;

  @override
  int get hashCode => Object.hash(
    query,
    folderId,
    tagId,
    favouritesOnly,
    origins == null ? null : Object.hashAllUnordered(origins!),
    kinds == null ? null : Object.hashAllUnordered(kinds!),
    since,
    before,
    withNote,
    batches,
  );
}

/// A saved batch as one entry of History: its folder, how many codes it
/// holds (repeats once) and how many scans, and in how many formats.
@immutable
final class BatchSummary {
  const BatchSummary({
    required this.folderId,
    required this.name,
    required this.codes,
    required this.scans,
    required this.formats,
  });

  final String folderId;
  final String name;

  /// The codes, each scanned again counted once.
  final int codes;

  /// Every scan.
  final int scans;

  /// How many formats the codes are in.
  final int formats;
}

/// One row of the History list: a code with its repeats folded in.
///
/// The same code scanned again (the same format and payload) is one entry
/// with [repeats]; a created code is always its own entry.
@immutable
final class HistoryEntry {
  const HistoryEntry({
    required this.code,
    required this.repeats,
    required this.favourite,
    required this.note,
    required this.tags,
    required this.folderName,
    this.batch,
  });

  /// The newest of the repeats: its id opens the result page and gets
  /// edits made from the list.
  final CodeRow code;

  /// How many times the code is in History: 1 when it is there once.
  final int repeats;

  /// Whether any of the repeats is a favourite.
  final bool favourite;

  /// The newest note among the repeats.
  final String? note;

  /// The names of [code]'s tags, by name.
  final List<String> tags;

  /// The name of [code]'s folder.
  final String? folderName;

  /// The saved batch this entry stands for, whose newest code is [code];
  /// `null` for a code.
  final BatchSummary? batch;

  /// The id of [code], or for a [batch], [batchEntryId] of its folder:
  /// what the selection holds.
  String get id => switch (batch) {
    final BatchSummary b => batchEntryId(b.folderId),
    null => code.id,
  };
}

const String _batchPrefix = 'batch:';

/// The id of the entry of the batch [folderId] in the History list.
String batchEntryId(String folderId) => '$_batchPrefix$folderId';

/// The folder of the batch entry [id]; `null` for the id of a code.
String? batchOfEntryId(String id) =>
    id.startsWith(_batchPrefix) ? id.substring(_batchPrefix.length) : null;

/// A folder with the number of codes in it.
typedef FolderCount = ({FolderRow folder, int codes});

/// A tag with the number of codes that carry it.
typedef TagCount = ({TagRow tag, int codes});

/// History: codes, their folders and tags, and search.
///
/// Deleting marks rows deleted and keeps them for sync; lists and search
/// never show them.
class HistoryRepository {
  HistoryRepository(this._db);

  final AppDatabase _db;

  // -------------------------------------------------------------------------
  // Codes.

  /// Puts [code] into History and returns its row.
  Future<CodeRow> add(NewCode code) async {
    final DateTime now = _db.now();
    return _db
        .into(_db.codes)
        .insertReturning(
          CodesCompanion.insert(
            id: _db.newId(),
            createdAt: now,
            updatedAt: now,
            origin: code.origin,
            format: code.format,
            payload: Value<String>(code.payload),
            bytes: Value<Uint8List?>(code.bytes),
            kind: Value<String>(code.kind),
            title: Value<String>(code.title),
            note: Value<String?>(code.note),
            folderId: Value<String?>(code.folderId),
            sourceDetail: Value<String?>(code.sourceDetail),
            latitude: Value<double?>(code.latitude),
            longitude: Value<double?>(code.longitude),
            design: Value<String?>(code.design),
            picture: Value<Uint8List?>(code.picture),
            details: Value<String?>(code.details),
          ),
        );
  }

  /// The code [id], or `null` when there is none or it is deleted.
  /// Adds [codes] in one transaction, in their order.
  Future<List<CodeRow>> addAll(Iterable<NewCode> codes) =>
      _db.transaction(() async {
        final List<CodeRow> rows = <CodeRow>[];
        for (final NewCode code in codes) {
          rows.add(await add(code));
        }
        return rows;
      });

  Future<CodeRow?> byId(String id) => _live(id).getSingleOrNull();

  /// The code [id] as it changes; `null` once deleted.
  Stream<CodeRow?> watchById(String id) => _live(id).watchSingleOrNull();

  SimpleSelectStatement<$CodesTable, CodeRow> _live(String id) =>
      _db.select(_db.codes)
        ..where(($CodesTable c) => c.id.equals(id) & c.deletedAt.isNull());

  /// The newest live code with the same [format] and [payload]: the same
  /// code scanned before.
  Future<CodeRow?> findSame(String format, String payload) =>
      (_db.select(_db.codes)
            ..where(
              ($CodesTable c) =>
                  c.format.equals(format) &
                  c.payload.equals(payload) &
                  c.deletedAt.isNull(),
            )
            ..orderBy(<OrderClauseGenerator<$CodesTable>>[
              ($CodesTable c) => OrderingTerm.desc(c.createdAt),
            ])
            ..limit(1))
          .getSingleOrNull();

  /// Changes the code [id]: the fields given are set, the rest kept.
  Future<void> edit(
    String id, {
    String? title,
    Value<String?> note = const Value<String?>.absent(),
    bool? favourite,
    Value<String?> folderId = const Value<String?>.absent(),
    Value<String?> design = const Value<String?>.absent(),
    Value<double?> latitude = const Value<double?>.absent(),
    Value<double?> longitude = const Value<double?>.absent(),
  }) => _update(
    id,
    CodesCompanion(
      title: Value<String>.absentIfNull(title),
      note: note,
      favourite: Value<bool>.absentIfNull(favourite),
      folderId: folderId,
      design: design,
      latitude: latitude,
      longitude: longitude,
    ),
  );

  /// Puts what [code] holds in place of the made code [id], as Edit in
  /// Create does: the format, the payload, the kind, the title and the
  /// design change; the id, the folder, the note, the tags and the place
  /// stay, and the change time moves on so sync carries it. Returns the
  /// code as it is now, or `null` when it is deleted.
  Future<CodeRow?> replace(String id, NewCode code) async {
    await _update(
      id,
      CodesCompanion(
        format: Value<String>(code.format),
        payload: Value<String>(code.payload),
        bytes: Value<Uint8List?>(code.bytes),
        kind: Value<String>(code.kind),
        title: Value<String>(code.title),
        sourceDetail: Value<String?>(code.sourceDetail),
        design: Value<String?>(code.design),
        details: Value<String?>(code.details),
      ),
    );
    return byId(id);
  }

  /// Marks the codes [ids] deleted.
  Future<void> delete(Iterable<String> ids) => _db.transaction(() async {
    final DateTime now = _db.now();
    final List<String> list = ids.toList();
    await (_db.update(
      _db.codes,
    )..where(($CodesTable c) => c.id.isIn(list) & c.deletedAt.isNull())).write(
      CodesCompanion(
        deletedAt: Value<DateTime?>(now),
        updatedAt: Value<DateTime>(now),
      ),
    );
    // My codes made from them go too.
    await (_db.update(_db.myCodes)..where(
          ($MyCodesTable m) => m.codeId.isIn(list) & m.deletedAt.isNull(),
        ))
        .write(
          MyCodesCompanion(
            deletedAt: Value<DateTime?>(now),
            updatedAt: Value<DateTime>(now),
          ),
        );
  });

  /// Brings back the codes [ids] deleted before, with the My codes that
  /// went with them: Undo.
  Future<void> restore(Iterable<String> ids) => _db.transaction(() async {
    final DateTime now = _db.now();
    for (final List<String> chunk in _chunks(ids)) {
      final List<CodeRow> codes =
          await (_db.select(_db.codes)..where(
                ($CodesTable c) => c.id.isIn(chunk) & c.deletedAt.isNotNull(),
              ))
              .get();
      for (final CodeRow code in codes) {
        // Only the My codes deleted with the code, not ones removed before.
        await (_db.update(_db.myCodes)..where(
              ($MyCodesTable m) =>
                  m.codeId.equals(code.id) &
                  m.deletedAt.equalsValue(code.deletedAt),
            ))
            .write(
              MyCodesCompanion(
                deletedAt: const Value<DateTime?>(null),
                updatedAt: Value<DateTime>(now),
              ),
            );
      }
      await (_db.update(_db.codes)..where(
            ($CodesTable c) => c.id.isIn(chunk) & c.deletedAt.isNotNull(),
          ))
          .write(
            CodesCompanion(
              deletedAt: const Value<DateTime?>(null),
              updatedAt: Value<DateTime>(now),
            ),
          );
    }
  });

  Future<void> _update(String id, CodesCompanion changes) async {
    await (_db.update(_db.codes)
          ..where(($CodesTable c) => c.id.equals(id) & c.deletedAt.isNull()))
        .write(changes.copyWith(updatedAt: Value<DateTime>(_db.now())));
  }

  // -------------------------------------------------------------------------
  // Lists and search.

  /// The codes [filter] lets through, newest first.
  Future<List<CodeRow>> list([HistoryFilter filter = const HistoryFilter()]) =>
      _query(filter).get();

  /// [list] as it changes.
  Stream<List<CodeRow>> watch([HistoryFilter filter = const HistoryFilter()]) =>
      _query(filter).watch();

  /// The newest [limit] codes [filter] lets through, as they change.
  Stream<List<CodeRow>> watchNewest(HistoryFilter filter, int limit) =>
      _query(filter, limit: limit).watch();

  Selectable<CodeRow> _query(HistoryFilter filter, {int? limit}) {
    final _Where w = _where(filter);
    final String sql =
        'SELECT c.* FROM codes c ${w.join} WHERE ${w.sql} '
        'ORDER BY c.created_at DESC, c.rowid DESC'
        '${limit == null ? '' : ' LIMIT ?'}';
    return _db
        .customSelect(
          sql,
          variables: <Variable<Object>>[
            ...w.args,
            if (limit != null) Variable<int>(limit),
          ],
          readsFrom: _reads,
        )
        .map((QueryRow row) => _db.codes.map(row.data));
  }

  Set<ResultSetImplementation<dynamic, dynamic>> get _reads =>
      <ResultSetImplementation<dynamic, dynamic>>{
        _db.codes,
        _db.codeTags,
        _db.tags,
        _db.folders,
        _db.codesSearch,
      };

  /// The `WHERE` of the codes [filter] lets through, over `codes c`.
  _Where _where(HistoryFilter filter) {
    final List<String> where = <String>['c.deleted_at IS NULL'];
    final List<Variable<Object>> args = <Variable<Object>>[];
    String join = '';

    final List<String> words = filter.words;
    // The trigram index finds parts of 3 characters or more; shorter words
    // are looked for with GLOB in the same indexed text.
    final List<String> long = <String>[
      for (final String w in words)
        if (w.runes.length >= 3) w,
    ];
    final List<String> short = <String>[
      for (final String w in words)
        if (w.runes.length < 3) w,
    ];
    if (words.isNotEmpty) {
      join = 'INNER JOIN codes_search ON codes_search.rowid = c.rowid';
    }
    if (long.isNotEmpty) {
      where.add('codes_search MATCH ?');
      args.add(Variable<String>(long.map(_phrase).join(' ')));
    }
    for (final String w in short) {
      where.add(
        '(codes_search.title GLOB ? OR codes_search.body GLOB ? '
        'OR codes_search.note GLOB ? OR codes_search.tags GLOB ?)',
      );
      final Variable<String> glob = Variable<String>('*${_anyCase(w)}*');
      args.addAll(<Variable<Object>>[glob, glob, glob, glob]);
    }
    if (filter.folderId case final String folder) {
      where.add('c.folder_id = ?');
      args.add(Variable<String>(folder));
    }
    if (filter.tagId case final String tag) {
      where.add(
        'EXISTS (SELECT 1 FROM code_tags ct WHERE ct.code_id = c.id '
        'AND ct.tag_id = ? AND ct.deleted_at IS NULL)',
      );
      args.add(Variable<String>(tag));
    }
    if (filter.favouritesOnly) {
      where.add('c.favourite = 1');
    }
    if (filter.origins case final Set<CodeOrigin> origins) {
      where.add(
        origins.isEmpty
            ? '0'
            : 'c.origin IN (${List<String>.filled(origins.length, '?').join(', ')})',
      );
      args.addAll(origins.map((CodeOrigin o) => Variable<String>(o.name)));
    }
    if (filter.kinds case final Set<String> kinds) {
      where.add(
        kinds.isEmpty
            ? '0'
            : 'c.kind IN (${List<String>.filled(kinds.length, '?').join(', ')})',
      );
      args.addAll(kinds.map(Variable<String>.new));
    }
    if (filter.since case final DateTime since) {
      where.add('c.created_at >= ?');
      args.add(Variable<int>(const EpochMs().toSql(since)));
    }
    if (filter.before case final DateTime before) {
      where.add('c.created_at < ?');
      args.add(Variable<int>(const EpochMs().toSql(before)));
    }
    if (filter.withNote) {
      where.add("trim(coalesce(c.note, '')) != ''");
    }
    if (filter.batches) {
      join =
          '$join LEFT JOIN folders bf ON bf.id = c.folder_id '
          'AND bf.batch = 1 AND bf.deleted_at IS NULL';
    }
    return (join: join, sql: where.join(' AND '), args: args);
  }

  // -------------------------------------------------------------------------
  // Entries: the list with repeats folded.

  /// Repeats are the same format and payload; a created code, and a code
  /// whose payload is not kept (a one-time password), are their own.
  static const String _repeatKey =
      "c.format, CASE WHEN c.payload = '' OR c.origin = 'created' "
      'THEN c.id ELSE c.payload END';

  /// What makes one entry of [filter]: the repeats of a code, or with
  /// [HistoryFilter.batches] every code of a saved batch (the join `bf`).
  static String _entryKey(HistoryFilter filter) => filter.batches
      ? "CASE WHEN bf.id IS NULL THEN c.format ELSE '' END, "
            'CASE WHEN bf.id IS NOT NULL THEN bf.id '
            "WHEN c.payload = '' OR c.origin = 'created' "
            'THEN c.id ELSE c.payload END'
      : _repeatKey;

  /// The entries [filter] lets through, newest first: [limit] of them from
  /// [offset]. Repeats are folded within what [filter] lets through.
  Future<List<HistoryEntry>> entries(
    HistoryFilter filter, {
    int offset = 0,
    int limit = 50,
  }) async {
    final _Where w = _where(filter);
    final String key = _entryKey(filter);
    final String batch = filter.batches
        ? 'bf.id AS batch_id, bf.name AS batch_name'
        : 'NULL AS batch_id, NULL AS batch_name';
    final String sql =
        '''
      WITH m AS (
        SELECT c.*, c.rowid AS rid, $batch,
          row_number() OVER (PARTITION BY $key
            ORDER BY c.created_at DESC, c.rowid DESC) AS nth,
          count(*) OVER (PARTITION BY $key) AS repeats,
          max(c.favourite) OVER (PARTITION BY $key) AS any_favourite
        FROM codes c ${w.join} WHERE ${w.sql}
      )
      SELECT m.*,
        CASE WHEN m.batch_id IS NULL THEN NULL ELSE (SELECT count(*) FROM
          (SELECT 1 FROM codes b WHERE b.folder_id = m.batch_id
            AND b.deleted_at IS NULL GROUP BY b.format,
            CASE WHEN b.payload = '' OR b.origin = 'created'
              THEN b.id ELSE b.payload END)) END AS batch_codes,
        CASE WHEN m.batch_id IS NULL THEN NULL ELSE (SELECT
          count(DISTINCT b.format) FROM codes b
          WHERE b.folder_id = m.batch_id AND b.deleted_at IS NULL)
          END AS batch_formats,
        CASE WHEN m.batch_id IS NOT NULL THEN NULL
          WHEN m.repeats > 1 THEN coalesce(
          (SELECT n.note FROM codes n WHERE n.format = m.format
            AND n.payload = m.payload AND n.origin != 'created'
            AND n.deleted_at IS NULL AND trim(coalesce(n.note, '')) != ''
            ORDER BY n.created_at DESC LIMIT 1), m.note)
          ELSE m.note END AS entry_note,
        (SELECT group_concat(name, char(31)) FROM (SELECT t.name FROM code_tags ct
          INNER JOIN tags t ON t.id = ct.tag_id
          WHERE ct.code_id = m.id AND ct.deleted_at IS NULL
            AND t.deleted_at IS NULL ORDER BY t.name COLLATE NOCASE)) AS tag_names,
        (SELECT f.name FROM folders f WHERE f.id = m.folder_id
          AND f.deleted_at IS NULL) AS folder_name
      FROM m WHERE m.nth = 1
      ORDER BY m.created_at DESC, m.rid DESC
      LIMIT ? OFFSET ?''';
    final List<QueryRow> rows = await _db
        .customSelect(
          sql,
          variables: <Variable<Object>>[
            ...w.args,
            Variable<int>(limit),
            Variable<int>(offset),
          ],
          readsFrom: _reads,
        )
        .get();
    return <HistoryEntry>[
      for (final QueryRow row in rows)
        HistoryEntry(
          code: _db.codes.map(row.data),
          batch: switch (row.readNullable<String>('batch_id')) {
            final String id => BatchSummary(
              folderId: id,
              name: row.read<String>('batch_name'),
              codes: row.read<int>('batch_codes'),
              scans: row.read<int>('repeats'),
              formats: row.read<int>('batch_formats'),
            ),
            null => null,
          },
          repeats: row.read<int>('repeats'),
          favourite: row.read<int>('any_favourite') != 0,
          note: row.readNullable<String>('entry_note'),
          tags: switch (row.readNullable<String>('tag_names')) {
            final String names => names.split('\u001f'),
            null => const <String>[],
          },
          folderName: row.readNullable<String>('folder_name'),
        ),
    ];
  }

  /// How many entries [filter] lets through.
  Future<int> countEntries(HistoryFilter filter) =>
      _countQuery(filter).getSingle();

  /// [countEntries] as it changes.
  Stream<int> watchEntryCount(HistoryFilter filter) =>
      _countQuery(filter).watchSingle();

  Selectable<int> _countQuery(HistoryFilter filter) {
    final _Where w = _where(filter);
    return _db
        .customSelect(
          'SELECT count(*) AS n FROM (SELECT 1 FROM codes c ${w.join} '
          'WHERE ${w.sql} GROUP BY ${_entryKey(filter)})',
          variables: w.args,
          readsFrom: _reads,
        )
        .map((QueryRow row) => row.read<int>('n'));
  }

  /// How many entries of each kind [filter] lets through, most first.
  Future<Map<String, int>> kindCounts(HistoryFilter filter) async {
    final _Where w = _where(filter);
    final List<QueryRow> rows = await _db
        .customSelect(
          'SELECT kind, count(*) AS n FROM (SELECT c.kind AS kind FROM codes c '
          '${w.join} WHERE ${w.sql} GROUP BY ${_entryKey(filter)}) '
          'GROUP BY kind ORDER BY n DESC, kind',
          variables: w.args,
          readsFrom: _reads,
        )
        .get();
    return <String, int>{
      for (final QueryRow row in rows)
        row.read<String>('kind'): row.read<int>('n'),
    };
  }

  /// The ids of every entry [filter] lets through, newest first: what
  /// "Select all" selects. A saved batch's is [batchEntryId].
  Future<List<String>> entryIds(HistoryFilter filter) async {
    final _Where w = _where(filter);
    final String key = _entryKey(filter);
    final String batch = filter.batches ? 'bf.id' : 'NULL';
    final List<QueryRow> rows = await _db
        .customSelect(
          '''
          SELECT id, batch_id FROM (
            SELECT c.id, c.created_at, c.rowid AS rid, $batch AS batch_id,
              row_number() OVER (PARTITION BY $key
                ORDER BY c.created_at DESC, c.rowid DESC) AS nth
            FROM codes c ${w.join} WHERE ${w.sql})
          WHERE nth = 1 ORDER BY created_at DESC, rid DESC''',
          variables: w.args,
          readsFrom: _reads,
        )
        .get();
    return <String>[
      for (final QueryRow row in rows)
        switch (row.readNullable<String>('batch_id')) {
          final String folder => batchEntryId(folder),
          null => row.read<String>('id'),
        },
    ];
  }

  /// The live codes [ids] and every repeat of them: what an action on
  /// entries of the list acts on. For the entry of a saved batch
  /// ([batchEntryId]), the codes in it, without repeats elsewhere.
  Future<List<String>> withRepeats(Iterable<String> ids) async {
    final Set<String> out = <String>{};
    final List<String> codes = <String>[];
    for (final String id in ids) {
      if (batchOfEntryId(id) case final String folder) {
        out.addAll(await codesOf(folder));
      } else {
        codes.add(id);
      }
    }
    for (final List<String> chunk in _chunks(codes)) {
      final String marks = List<String>.filled(chunk.length, '?').join(', ');
      final List<QueryRow> rows = await _db
          .customSelect(
            '''
            SELECT c.id FROM codes c WHERE c.deleted_at IS NULL AND (
              c.id IN ($marks)
              OR (c.payload != '' AND c.origin != 'created' AND EXISTS (
                SELECT 1 FROM codes h WHERE h.id IN ($marks)
                  AND h.format = c.format AND h.payload = c.payload
                  AND h.origin != 'created')))''',
            variables: <Variable<Object>>[
              ...chunk.map(Variable<String>.new),
              ...chunk.map(Variable<String>.new),
            ],
            readsFrom: <ResultSetImplementation<dynamic, dynamic>>{_db.codes},
          )
          .get();
      out.addAll(rows.map((QueryRow row) => row.read<String>('id')));
    }
    return out.toList();
  }

  /// The ids of the live codes in the folder [folderId].
  Future<List<String>> codesOf(String folderId) async => <String>[
    for (final CodeRow c
        in await (_db.select(_db.codes)..where(
              ($CodesTable c) =>
                  c.folderId.equals(folderId) & c.deletedAt.isNull(),
            ))
            .get())
      c.id,
  ];

  /// Marks the codes [ids] favourites, or not.
  Future<void> setFavourite(Iterable<String> ids, bool favourite) =>
      _updateAll(ids, CodesCompanion(favourite: Value<bool>(favourite)));

  /// Puts the codes [ids] into the folder [folderId], or out of any folder.
  Future<void> moveToFolder(Iterable<String> ids, String? folderId) =>
      _updateAll(ids, CodesCompanion(folderId: Value<String?>(folderId)));

  /// Puts the tag [tagId] on the codes [ids], keeping their other tags.
  Future<void> addTag(Iterable<String> ids, String tagId) =>
      _db.transaction(() async {
        for (final String id in ids) {
          final Set<String> tags = <String>{
            for (final TagRow t in await tagsOf(id)) t.id,
          };
          if (tags.add(tagId)) {
            await setTags(id, tags);
          }
        }
      });

  Future<void> _updateAll(Iterable<String> ids, CodesCompanion changes) =>
      _db.transaction(() async {
        final DateTime now = _db.now();
        for (final List<String> chunk in _chunks(ids)) {
          await (_db.update(_db.codes)..where(
                ($CodesTable c) => c.id.isIn(chunk) & c.deletedAt.isNull(),
              ))
              .write(changes.copyWith(updatedAt: Value<DateTime>(now)));
        }
      });

  /// [ids] in lists of at most 500: SQLite limits the variables of a
  /// statement.
  static Iterable<List<String>> _chunks(Iterable<String> ids) sync* {
    final List<String> list = ids.toList();
    for (int i = 0; i < list.length; i += 500) {
      yield list.sublist(i, math.min(i + 500, list.length));
    }
  }

  /// Fires after every change to History: codes, folders and tags.
  Stream<void> watchChanges() => _db
      .tableUpdates(
        TableUpdateQuery.onAllTables(
          <ResultSetImplementation<dynamic, dynamic>>[
            _db.codes,
            _db.codeTags,
            _db.tags,
            _db.folders,
          ],
        ),
      )
      .map((Set<TableUpdate> _) {});

  /// Every word as an FTS5 string, so quotes and operators in it are text.
  static String _phrase(String word) => '"${word.replaceAll('"', '""')}"';

  /// [word] as a GLOB pattern that ignores case in every script (LIKE
  /// ignores it for ASCII only): "Ер" becomes `[Ее][Рр]`.
  static String _anyCase(String word) {
    final StringBuffer out = StringBuffer();
    for (final int rune in word.runes) {
      final String c = String.fromCharCode(rune);
      final Set<String> cases = <String>{c, c.toLowerCase(), c.toUpperCase()}
        ..removeWhere((String v) => v.runes.length != 1);
      if (cases.length > 1) {
        out.write('[${cases.join()}]');
      } else if ('*?['.contains(c)) {
        out.write('[$c]');
      } else {
        out.write(c);
      }
    }
    return out.toString();
  }

  /// Writes the search index again from the codes. Needed after a `VACUUM`,
  /// which may renumber the rows the index is tied to.
  Future<void> rebuildSearch() => _db.transaction(() async {
    await _db.customStatement('DELETE FROM codes_search');
    await _db.customStatement('''
      INSERT INTO codes_search (rowid, title, body, note, tags)
        SELECT c.rowid, c.title, c.payload, coalesce(c.note, ''),
          coalesce((SELECT group_concat(t.name, ' ') FROM code_tags ct
            INNER JOIN tags t ON t.id = ct.tag_id
            WHERE ct.code_id = c.id AND ct.deleted_at IS NULL
              AND t.deleted_at IS NULL), '')
        FROM codes c WHERE c.deleted_at IS NULL''');
  });

  // -------------------------------------------------------------------------
  // Folders.

  /// A new folder at the end of the list; [batch] for the folder of a
  /// batch scan.
  Future<FolderRow> addFolder(String name, {bool batch = false}) async {
    final DateTime now = _db.now();
    final int last = await _last(_db.folders, _db.folders.position);
    return _db
        .into(_db.folders)
        .insertReturning(
          FoldersCompanion.insert(
            id: _db.newId(),
            createdAt: now,
            updatedAt: now,
            name: name,
            position: Value<int>(last + 1),
            batch: Value<bool>(batch),
          ),
        );
  }

  /// The live folder [id] as it changes; `null` when there is none.
  Stream<FolderRow?> watchFolder(String id) =>
      (_db.select(
            _db.folders,
          )..where(($FoldersTable f) => f.id.equals(id) & f.deletedAt.isNull()))
          .watchSingleOrNull();

  /// The live folders in their order.
  Stream<List<FolderRow>> watchFolders() =>
      (_db.select(_db.folders)
            ..where(($FoldersTable f) => f.deletedAt.isNull())
            ..orderBy(<OrderClauseGenerator<$FoldersTable>>[
              ($FoldersTable f) => OrderingTerm.asc(f.position),
              ($FoldersTable f) => OrderingTerm.asc(f.createdAt),
            ]))
          .watch();

  /// The live folders in their order, each with the number of live codes
  /// in it.
  Stream<List<FolderCount>> watchFolderCounts() => _db
      .customSelect(
        'SELECT f.*, (SELECT count(*) FROM codes c WHERE c.folder_id = f.id '
        'AND c.deleted_at IS NULL) AS n FROM folders f '
        'WHERE f.deleted_at IS NULL ORDER BY f.position, f.created_at',
        readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
          _db.folders,
          _db.codes,
        },
      )
      .map(
        (QueryRow row) =>
            (folder: _db.folders.map(row.data), codes: row.read<int>('n')),
      )
      .watch();

  /// Renames the folder [id].
  Future<void> renameFolder(String id, String name) async {
    await (_db.update(_db.folders)
          ..where(($FoldersTable f) => f.id.equals(id) & f.deletedAt.isNull()))
        .write(
          FoldersCompanion(
            name: Value<String>(name),
            updatedAt: Value<DateTime>(_db.now()),
          ),
        );
  }

  /// Puts the folders in the order of [ids].
  Future<void> reorderFolders(List<String> ids) => _db.transaction(() async {
    final DateTime now = _db.now();
    for (int i = 0; i < ids.length; i++) {
      await (_db.update(
        _db.folders,
      )..where(($FoldersTable f) => f.id.equals(ids[i]))).write(
        FoldersCompanion(
          position: Value<int>(i),
          updatedAt: Value<DateTime>(now),
        ),
      );
    }
  });

  /// Marks the folder [id] deleted; its codes stay in History, out of any
  /// folder.
  Future<void> deleteFolder(String id) => _db.transaction(() async {
    final DateTime now = _db.now();
    await (_db.update(
      _db.folders,
    )..where(($FoldersTable f) => f.id.equals(id))).write(
      FoldersCompanion(
        deletedAt: Value<DateTime?>(now),
        updatedAt: Value<DateTime>(now),
      ),
    );
    await (_db.update(
      _db.codes,
    )..where(($CodesTable c) => c.folderId.equals(id))).write(
      CodesCompanion(
        folderId: const Value<String?>(null),
        updatedAt: Value<DateTime>(now),
      ),
    );
  });

  /// Deletes the batch [id]: the folder and the codes in it, which keep
  /// their folder so [restoreBatch] can bring both back. The ids of the
  /// codes deleted.
  Future<List<String>> deleteBatch(String id) => _db.transaction(() async {
    final List<String> ids = await codesOf(id);
    if (ids.isNotEmpty) {
      await delete(ids);
    }
    final DateTime now = _db.now();
    await (_db.update(_db.folders)
          ..where(($FoldersTable f) => f.id.equals(id) & f.deletedAt.isNull()))
        .write(
          FoldersCompanion(
            deletedAt: Value<DateTime?>(now),
            updatedAt: Value<DateTime>(now),
          ),
        );
    return ids;
  });

  /// Brings back the batch [id] and its codes [ids] that [deleteBatch]
  /// deleted: Undo.
  Future<void> restoreBatch(String id, Iterable<String> ids) =>
      _db.transaction(() async {
        await (_db.update(_db.folders)..where(
              ($FoldersTable f) => f.id.equals(id) & f.deletedAt.isNotNull(),
            ))
            .write(
              FoldersCompanion(
                deletedAt: const Value<DateTime?>(null),
                updatedAt: Value<DateTime>(_db.now()),
              ),
            );
        await restore(ids);
      });

  // -------------------------------------------------------------------------
  // Tags.

  /// The live tag called [name], ignoring case, made when there is none.
  Future<TagRow> tag(String name) async {
    final String clean = name.trim();
    final TagRow? found =
        await (_db.select(_db.tags)..where(
              ($TagsTable t) =>
                  t.deletedAt.isNull() &
                  t.name.collate(Collate.noCase).equals(clean),
            ))
            .getSingleOrNull();
    if (found != null) {
      return found;
    }
    final DateTime now = _db.now();
    return _db
        .into(_db.tags)
        .insertReturning(
          TagsCompanion.insert(
            id: _db.newId(),
            createdAt: now,
            updatedAt: now,
            name: clean,
          ),
        );
  }

  /// The live tags by name.
  Stream<List<TagRow>> watchTags() =>
      (_db.select(_db.tags)
            ..where(($TagsTable t) => t.deletedAt.isNull())
            ..orderBy(<OrderClauseGenerator<$TagsTable>>[
              ($TagsTable t) =>
                  OrderingTerm.asc(t.name.collate(Collate.noCase)),
            ]))
          .watch();

  /// The live tags by name, each with the number of live codes that carry
  /// it.
  Stream<List<TagCount>> watchTagCounts() => _db
      .customSelect(
        'SELECT t.*, (SELECT count(*) FROM code_tags ct INNER JOIN codes c '
        'ON c.id = ct.code_id WHERE ct.tag_id = t.id AND ct.deleted_at IS NULL '
        'AND c.deleted_at IS NULL) AS n FROM tags t '
        'WHERE t.deleted_at IS NULL ORDER BY t.name COLLATE NOCASE',
        readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
          _db.tags,
          _db.codeTags,
          _db.codes,
        },
      )
      .map(
        (QueryRow row) =>
            (tag: _db.tags.map(row.data), codes: row.read<int>('n')),
      )
      .watch();

  /// The live tags on the code [codeId], by name.
  Future<List<TagRow>> tagsOf(String codeId) {
    final JoinedSelectStatement<HasResultSet, dynamic> query =
        _db.select(_db.tags).join(<Join<HasResultSet, dynamic>>[
            innerJoin(
              _db.codeTags,
              _db.codeTags.tagId.equalsExp(_db.tags.id) &
                  _db.codeTags.codeId.equals(codeId) &
                  _db.codeTags.deletedAt.isNull(),
            ),
          ])
          ..where(_db.tags.deletedAt.isNull())
          ..orderBy(<OrderingTerm>[
            OrderingTerm.asc(_db.tags.name.collate(Collate.noCase)),
          ]);
    return query.map((TypedResult row) => row.readTable(_db.tags)).get();
  }

  /// Makes [tagIds] the tags of the code [codeId]: links that go are marked
  /// deleted, links that come back are revived.
  Future<void> setTags(String codeId, Set<String> tagIds) =>
      _db.transaction(() async {
        final DateTime now = _db.now();
        final List<CodeTagRow> links = await (_db.select(
          _db.codeTags,
        )..where(($CodeTagsTable l) => l.codeId.equals(codeId))).get();
        final Map<String, CodeTagRow> byTag = <String, CodeTagRow>{
          for (final CodeTagRow l in links) l.tagId: l,
        };
        for (final CodeTagRow link in links) {
          if (!tagIds.contains(link.tagId) && link.deletedAt == null) {
            await (_db.update(_db.codeTags)..where(
                  ($CodeTagsTable l) =>
                      l.codeId.equals(codeId) & l.tagId.equals(link.tagId),
                ))
                .write(
                  CodeTagsCompanion(
                    deletedAt: Value<DateTime?>(now),
                    updatedAt: Value<DateTime>(now),
                  ),
                );
          }
        }
        for (final String tagId in tagIds) {
          final CodeTagRow? link = byTag[tagId];
          if (link == null) {
            await _db
                .into(_db.codeTags)
                .insert(
                  CodeTagsCompanion.insert(
                    codeId: codeId,
                    tagId: tagId,
                    createdAt: now,
                    updatedAt: now,
                  ),
                );
          } else if (link.deletedAt != null) {
            await (_db.update(_db.codeTags)..where(
                  ($CodeTagsTable l) =>
                      l.codeId.equals(codeId) & l.tagId.equals(tagId),
                ))
                .write(
                  CodeTagsCompanion(
                    deletedAt: const Value<DateTime?>(null),
                    updatedAt: Value<DateTime>(now),
                  ),
                );
          }
        }
        await _update(codeId, const CodesCompanion());
      });

  /// Renames the tag [id].
  Future<void> renameTag(String id, String name) async {
    await (_db.update(
      _db.tags,
    )..where(($TagsTable t) => t.id.equals(id) & t.deletedAt.isNull())).write(
      TagsCompanion(
        name: Value<String>(name.trim()),
        updatedAt: Value<DateTime>(_db.now()),
      ),
    );
  }

  /// Marks the tag [id] and its links deleted.
  Future<void> deleteTag(String id) => _db.transaction(() async {
    final DateTime now = _db.now();
    await (_db.update(_db.codeTags)..where(
          ($CodeTagsTable l) => l.tagId.equals(id) & l.deletedAt.isNull(),
        ))
        .write(
          CodeTagsCompanion(
            deletedAt: Value<DateTime?>(now),
            updatedAt: Value<DateTime>(now),
          ),
        );
    await (_db.update(
      _db.tags,
    )..where(($TagsTable t) => t.id.equals(id))).write(
      TagsCompanion(
        deletedAt: Value<DateTime?>(now),
        updatedAt: Value<DateTime>(now),
      ),
    );
  });

  // -------------------------------------------------------------------------
  // Clearing (Settings › Privacy).

  /// Marks every code deleted, scanned and created, with the My codes made
  /// from them: Clear History. Returns how many codes went.
  Future<int> clear() => _deleteWhere('');

  /// Marks deleted the codes put into History before [cutoff]: how long
  /// History keeps codes. Favourites and codes in My codes stay, as the user
  /// chose to keep them. Returns how many codes went.
  Future<int> deleteOlderThan(DateTime cutoff) => _deleteWhere(
    'AND created_at < ? AND favourite = 0 AND id NOT IN '
    '(SELECT code_id FROM my_codes WHERE deleted_at IS NULL)',
    <Variable<Object>>[Variable<int>(cutoff.toUtc().millisecondsSinceEpoch)],
  );

  Future<int> _deleteWhere(
    String condition, [
    List<Variable<Object>> args = const <Variable<Object>>[],
  ]) => _db.transaction(() async {
    final List<String> ids = <String>[
      for (final QueryRow r
          in await _db
              .customSelect(
                'SELECT id FROM codes WHERE deleted_at IS NULL $condition',
                variables: args,
              )
              .get())
        r.read<String>('id'),
    ];
    if (ids.isNotEmpty) {
      await delete(ids);
      // No Undo here: the marks keep only what sync needs.
      for (final List<String> chunk in _chunks(ids)) {
        await (_db.update(
          _db.codes,
        )..where(($CodesTable c) => c.id.isIn(chunk))).write(_blank);
      }
    }
    return ids.length;
  });

  /// What a deletion mark keeps of a code: nothing but what sync needs.
  static const CodesCompanion _blank = CodesCompanion(
    payload: Value<String>(''),
    bytes: Value<Uint8List?>(null),
    title: Value<String>(''),
    note: Value<String?>(null),
    sourceDetail: Value<String?>(null),
    latitude: Value<double?>(null),
    longitude: Value<double?>(null),
    design: Value<String?>(null),
    picture: Value<Uint8List?>(null),
    details: Value<String?>(null),
  );

  /// Empties the codes deleted before [cutoff]: one by one they were kept
  /// whole for Undo, which is long over. The marks stay for sync, and keep
  /// their times, so nothing is sent again. Returns how many were emptied.
  Future<int> purgeDeletedBefore(DateTime cutoff) =>
      (_db.update(_db.codes)..where(
            ($CodesTable c) =>
                c.deletedAt.isSmallerThanValue(
                  cutoff.toUtc().millisecondsSinceEpoch,
                ) &
                (c.payload.equals('').not() |
                    c.bytes.isNotNull() |
                    c.title.equals('').not() |
                    c.note.isNotNull() |
                    c.sourceDetail.isNotNull() |
                    c.latitude.isNotNull() |
                    c.design.isNotNull() |
                    c.picture.isNotNull() |
                    c.details.isNotNull()),
          ))
          .write(_blank);

  /// Deletes the pictures of every code, deleted ones too: Pictures of
  /// the codes turned off. The codes are not touched otherwise, nor marked
  /// changed: the pictures are this device's to keep, and sync carries
  /// none from a device that keeps none. Returns how many went.
  Future<int> deletePictures() =>
      (_db.update(_db.codes)..where(($CodesTable c) => c.picture.isNotNull()))
          .write(const CodesCompanion(picture: Value<Uint8List?>(null)));

  Future<int> _last(TableInfo<Table, dynamic> table, Column<int> column) async {
    final Expression<int> max = column.max();
    final TypedResult row = await (_db.selectOnly(
      table,
    )..addColumns(<Expression<Object>>[max])).getSingle();
    return row.read(max) ?? -1;
  }
}

/// The `WHERE` of a filter: a join, the conditions and their values.
typedef _Where = ({String join, String sql, List<Variable<Object>> args});
