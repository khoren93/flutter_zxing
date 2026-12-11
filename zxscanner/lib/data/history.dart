import 'package:drift/drift.dart';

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
}

/// Which codes of History to show.
final class HistoryFilter {
  const HistoryFilter({
    this.query = '',
    this.folderId,
    this.tagId,
    this.favouritesOnly = false,
    this.origins,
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
}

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
  }) => _update(
    id,
    CodesCompanion(
      title: Value<String>.absentIfNull(title),
      note: note,
      favourite: Value<bool>.absentIfNull(favourite),
      folderId: folderId,
      design: design,
    ),
  );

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

  /// Brings back the codes [ids] deleted before: Undo.
  Future<void> restore(Iterable<String> ids) async {
    await (_db.update(_db.codes)..where(
          ($CodesTable c) => c.id.isIn(ids.toList()) & c.deletedAt.isNotNull(),
        ))
        .write(
          CodesCompanion(
            deletedAt: const Value<DateTime?>(null),
            updatedAt: Value<DateTime>(_db.now()),
          ),
        );
  }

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

  Selectable<CodeRow> _query(HistoryFilter filter) {
    final List<String> where = <String>['c.deleted_at IS NULL'];
    final List<Variable<Object>> args = <Variable<Object>>[];
    String join = '';

    final List<String> words = filter.query
        .trim()
        .split(RegExp(r'\s+'))
        .where((String w) => w.isNotEmpty)
        .toList();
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
    final String sql =
        'SELECT c.* FROM codes c $join WHERE ${where.join(' AND ')} '
        'ORDER BY c.created_at DESC, c.rowid DESC';
    return _db
        .customSelect(
          sql,
          variables: args,
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
            _db.codes,
            _db.codeTags,
            _db.tags,
            _db.codesSearch,
          },
        )
        .map((QueryRow row) => _db.codes.map(row.data));
  }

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

  /// A new folder at the end of the list.
  Future<FolderRow> addFolder(String name) async {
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
          ),
        );
  }

  /// The live folders in their order.
  Stream<List<FolderRow>> watchFolders() =>
      (_db.select(_db.folders)
            ..where(($FoldersTable f) => f.deletedAt.isNull())
            ..orderBy(<OrderClauseGenerator<$FoldersTable>>[
              ($FoldersTable f) => OrderingTerm.asc(f.position),
              ($FoldersTable f) => OrderingTerm.asc(f.createdAt),
            ]))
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
    }
    return ids.length;
  });

  Future<int> _last(TableInfo<Table, dynamic> table, Column<int> column) async {
    final Expression<int> max = column.max();
    final TypedResult row = await (_db.selectOnly(
      table,
    )..addColumns(<Expression<Object>>[max])).getSingle();
    return row.read(max) ?? -1;
  }
}
