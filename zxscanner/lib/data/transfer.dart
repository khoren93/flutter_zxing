import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show immutable, listEquals;

import 'db/database.dart';
import 'history.dart';

/// A code as it travels in an export file: its own fields, and its folder
/// and tags by name, so it means the same on another device.
@immutable
final class TransferCode {
  const TransferCode({
    required this.payload,
    required this.format,
    this.createdAt,
    this.origin = CodeOrigin.imported,
    this.kind = 'text',
    this.title = '',
    this.bytes,
    this.favourite = false,
    this.note,
    this.folder,
    this.batch = false,
    this.tags = const <String>[],
    this.latitude,
    this.longitude,
    this.sourceDetail,
    this.design,
    this.picture,
    this.details,
    this.id,
  });

  final String payload;

  /// The library's format name, such as `qrCode`.
  final String format;

  /// When it was put into History, in UTC; `null` when the file does not
  /// say, and the import takes the moment it runs.
  final DateTime? createdAt;
  final CodeOrigin origin;
  final String kind;
  final String title;
  final Uint8List? bytes;
  final bool favourite;
  final String? note;
  final String? folder;

  /// Whether [folder] is a saved batch.
  final bool batch;
  final List<String> tags;
  final double? latitude;
  final double? longitude;
  final String? sourceDetail;
  final String? design;

  /// The picture of the code as scanned (`code_picture.dart`).
  final Uint8List? picture;

  /// What the engine told of the code when it read it (`code_details.dart`).
  final String? details;

  /// The code's id where it came from: a backup links My codes by it.
  final String? id;

  TransferCode copyWith({
    bool withNotes = true,
    bool withPlaces = true,
    bool withId = true,
  }) => TransferCode(
    payload: payload,
    format: format,
    createdAt: createdAt,
    origin: origin,
    kind: kind,
    title: title,
    bytes: bytes,
    favourite: favourite,
    note: withNotes ? note : null,
    folder: withNotes ? folder : null,
    batch: withNotes && batch,
    tags: withNotes ? tags : const <String>[],
    latitude: withPlaces ? latitude : null,
    longitude: withPlaces ? longitude : null,
    sourceDetail: sourceDetail,
    design: design,
    picture: picture,
    details: details,
    id: withId ? id : null,
  );

  @override
  bool operator ==(Object other) =>
      other is TransferCode &&
      other.payload == payload &&
      other.format == format &&
      other.createdAt == createdAt &&
      other.origin == origin &&
      other.kind == kind &&
      other.title == title &&
      listEquals(other.bytes, bytes) &&
      other.favourite == favourite &&
      other.note == note &&
      other.folder == folder &&
      other.batch == batch &&
      listEquals(other.tags, tags) &&
      other.latitude == latitude &&
      other.longitude == longitude &&
      other.sourceDetail == sourceDetail &&
      other.design == design &&
      listEquals(other.picture, picture) &&
      other.details == details &&
      other.id == id;

  @override
  int get hashCode => Object.hash(
    payload,
    format,
    createdAt,
    origin,
    kind,
    title,
    favourite,
    note,
    folder,
    batch,
    Object.hashAll(tags),
    latitude,
    longitude,
    sourceDetail,
    design,
    details,
    id,
  );

  @override
  String toString() => 'TransferCode($format, "$payload", $createdAt)';
}

/// One of the user's Create styles in a backup.
typedef TransferStyle = ({String name, String style});

/// Everything of History for another device: the codes, the folders in
/// their order, every tag, the Create styles and My codes.
@immutable
final class Backup {
  const Backup({
    required this.codes,
    this.folders = const <String>[],
    this.tags = const <String>[],
    this.styles = const <TransferStyle>[],
    this.myCodes = const <String>[],
  });

  /// Newest first, each with its [TransferCode.id].
  final List<TransferCode> codes;

  /// Folder names in their order.
  final List<String> folders;

  /// Every tag name, also those on no code.
  final List<String> tags;
  final List<TransferStyle> styles;

  /// The ids of the codes in My codes, in their order.
  final List<String> myCodes;
}

/// What an import did.
typedef ImportSummary = ({int added, int skipped});

/// Export and import of History: reads codes out for a file and puts the
/// codes of a file back, skipping those already there.
class TransferRepository {
  TransferRepository(this._db);

  final AppDatabase _db;

  // -------------------------------------------------------------------------
  // Export.

  /// The live codes [ids], or every live code when `null`, newest first,
  /// with their folders and tags.
  Future<List<TransferCode>> codes([Iterable<String>? ids]) async {
    final Map<String, FolderRow> folders = <String, FolderRow>{
      for (final FolderRow f in await (_db.select(
        _db.folders,
      )..where(($FoldersTable f) => f.deletedAt.isNull())).get())
        f.id: f,
    };
    final Map<String, List<String>> tags = <String, List<String>>{};
    for (final QueryRow row
        in await _db
            .customSelect(
              'SELECT ct.code_id AS code, t.name AS name FROM code_tags ct '
              'INNER JOIN tags t ON t.id = ct.tag_id '
              'WHERE ct.deleted_at IS NULL AND t.deleted_at IS NULL '
              'ORDER BY t.name COLLATE NOCASE',
            )
            .get()) {
      (tags[row.read<String>('code')] ??= <String>[]).add(
        row.read<String>('name'),
      );
    }
    final List<CodeRow> rows = <CodeRow>[];
    if (ids == null) {
      rows.addAll(await _live(null));
    } else {
      final List<String> list = ids.toSet().toList();
      for (int i = 0; i < list.length; i += 500) {
        rows.addAll(
          await _live(
            list.sublist(i, i + 500 > list.length ? list.length : i + 500),
          ),
        );
      }
      rows.sort(_newestFirst);
    }
    return <TransferCode>[
      for (final CodeRow c in rows)
        TransferCode(
          id: c.id,
          payload: c.payload,
          format: c.format,
          createdAt: c.createdAt,
          origin: c.origin,
          kind: c.kind,
          title: c.title,
          bytes: c.bytes,
          favourite: c.favourite,
          note: c.note,
          folder: folders[c.folderId]?.name,
          batch: folders[c.folderId]?.batch ?? false,
          tags: tags[c.id] ?? const <String>[],
          latitude: c.latitude,
          longitude: c.longitude,
          sourceDetail: c.sourceDetail,
          design: c.design,
          picture: c.picture,
          details: c.details,
        ),
    ];
  }

  static int _newestFirst(CodeRow a, CodeRow b) =>
      b.createdAt.compareTo(a.createdAt);

  Future<List<CodeRow>> _live(List<String>? ids) =>
      (_db.select(_db.codes)
            ..where(
              ($CodesTable c) => ids == null
                  ? c.deletedAt.isNull()
                  : c.deletedAt.isNull() & c.id.isIn(ids),
            )
            ..orderBy(<OrderClauseGenerator<$CodesTable>>[
              ($CodesTable c) => OrderingTerm.desc(c.createdAt),
            ]))
          .get();

  /// How many live codes History holds, repeats counted.
  Future<int> count() async {
    final Expression<int> n = _db.codes.id.count();
    final TypedResult row =
        await (_db.selectOnly(_db.codes)
              ..addColumns(<Expression<Object>>[n])
              ..where(_db.codes.deletedAt.isNull()))
            .getSingle();
    return row.read(n) ?? 0;
  }

  /// Everything for another device.
  Future<Backup> backup() async {
    final List<FolderRow> folders =
        await (_db.select(_db.folders)
              ..where(($FoldersTable f) => f.deletedAt.isNull())
              ..orderBy(<OrderClauseGenerator<$FoldersTable>>[
                ($FoldersTable f) => OrderingTerm.asc(f.position),
                ($FoldersTable f) => OrderingTerm.asc(f.createdAt),
              ]))
            .get();
    final List<TagRow> tags =
        await (_db.select(_db.tags)
              ..where(($TagsTable t) => t.deletedAt.isNull())
              ..orderBy(<OrderClauseGenerator<$TagsTable>>[
                ($TagsTable t) =>
                    OrderingTerm.asc(t.name.collate(Collate.noCase)),
              ]))
            .get();
    final List<StylePresetRow> styles =
        await (_db.select(_db.stylePresets)
              ..where(($StylePresetsTable p) => p.deletedAt.isNull())
              ..orderBy(<OrderClauseGenerator<$StylePresetsTable>>[
                ($StylePresetsTable p) => OrderingTerm.asc(p.position),
              ]))
            .get();
    final List<MyCodeRow> mine =
        await (_db.select(_db.myCodes)
              ..where(($MyCodesTable m) => m.deletedAt.isNull())
              ..orderBy(<OrderClauseGenerator<$MyCodesTable>>[
                ($MyCodesTable m) => OrderingTerm.asc(m.position),
              ]))
            .get();
    final List<TransferCode> all = await codes();
    final Set<String> live = <String>{for (final TransferCode c in all) c.id!};
    return Backup(
      codes: all,
      folders: <String>[for (final FolderRow f in folders) f.name],
      tags: <String>[for (final TagRow t in tags) t.name],
      styles: <TransferStyle>[
        for (final StylePresetRow p in styles) (name: p.name, style: p.style),
      ],
      myCodes: <String>[
        for (final MyCodeRow m in mine)
          if (live.contains(m.codeId)) m.codeId,
      ],
    );
  }

  // -------------------------------------------------------------------------
  // Import.

  /// Puts [codes] into History, oldest first so the order stays. A code
  /// already there is skipped: the same text, format and time, or, for a
  /// code whose file gave no time, the same text and format. Folders and
  /// tags are found by name, or made. Without [pictures] (Settings ›
  /// Privacy), the pictures of the codes are left out.
  Future<ImportSummary> importCodes(
    List<TransferCode> codes, {
    bool pictures = true,
  }) => _db.transaction(() async {
    final _Import run = await _Import.start(_db, pictures: pictures);
    for (final TransferCode code in codes.reversed) {
      await run.put(code);
    }
    return (added: run.added, skipped: run.skipped);
  });

  /// Puts a [backup] into History: its folders and tags (also empty ones),
  /// its codes as [importCodes] does, its Create styles and My codes. A
  /// style with the same name and look is kept once; a code already in My
  /// codes stays once. Without [pictures], as [importCodes].
  Future<ImportSummary> restore(Backup backup, {bool pictures = true}) =>
      _db.transaction(() async {
        final _Import run = await _Import.start(_db, pictures: pictures);
        for (final String name in backup.folders) {
          await run.folder(name);
        }
        for (final String name in backup.tags) {
          await run.tag(name);
        }
        for (final TransferCode code in backup.codes.reversed) {
          await run.put(code);
        }
        await _restoreStyles(backup.styles);
        await _restoreMyCodes(<String>[
          for (final String id in backup.myCodes)
            if (run.ids[id] case final String mapped) mapped,
        ]);
        return (added: run.added, skipped: run.skipped);
      });

  Future<void> _restoreStyles(List<TransferStyle> styles) async {
    final List<StylePresetRow> have = await (_db.select(
      _db.stylePresets,
    )..where(($StylePresetsTable p) => p.deletedAt.isNull())).get();
    final Set<(String, String)> known = <(String, String)>{
      for (final StylePresetRow p in have) (p.name, p.style),
    };
    int position = <int>[
      -1,
      for (final StylePresetRow p in have) p.position,
    ].reduce((int a, int b) => a > b ? a : b);
    for (final TransferStyle s in styles) {
      if (!known.add((s.name, s.style))) {
        continue;
      }
      final DateTime now = _db.now();
      await _db
          .into(_db.stylePresets)
          .insert(
            StylePresetsCompanion.insert(
              id: _db.newId(),
              createdAt: now,
              updatedAt: now,
              name: s.name,
              style: s.style,
              position: Value<int>(++position),
            ),
          );
    }
  }

  Future<void> _restoreMyCodes(List<String> codeIds) async {
    final List<MyCodeRow> have = await (_db.select(
      _db.myCodes,
    )..where(($MyCodesTable m) => m.deletedAt.isNull())).get();
    final Set<String> known = <String>{
      for (final MyCodeRow m in have) m.codeId,
    };
    int position = <int>[
      -1,
      for (final MyCodeRow m in have) m.position,
    ].reduce((int a, int b) => a > b ? a : b);
    for (final String id in codeIds) {
      if (!known.add(id)) {
        continue;
      }
      final DateTime now = _db.now();
      await _db
          .into(_db.myCodes)
          .insert(
            MyCodesCompanion.insert(
              id: _db.newId(),
              createdAt: now,
              updatedAt: now,
              codeId: id,
              position: Value<int>(++position),
            ),
          );
    }
  }
}

/// One import as it runs: the folders and tags found so far by name, and
/// the ids codes of the file got here.
class _Import {
  _Import(
    this._db,
    this._history,
    this._folders,
    this._lastFolder, {
    required this.pictures,
  });

  static Future<_Import> start(AppDatabase db, {required bool pictures}) async {
    final List<FolderRow> folders = await (db.select(
      db.folders,
    )..where(($FoldersTable f) => f.deletedAt.isNull())).get();
    int last = -1;
    for (final FolderRow f in folders) {
      if (f.position > last) {
        last = f.position;
      }
    }
    return _Import(
      db,
      HistoryRepository(db),
      <String, String>{
        for (final FolderRow f in folders) f.name.toLowerCase(): f.id,
      },
      last,
      pictures: pictures,
    );
  }

  /// Whether the pictures of the codes are kept.
  final bool pictures;

  final AppDatabase _db;
  final HistoryRepository _history;

  /// Folder ids by their names in lower case.
  final Map<String, String> _folders;
  int _lastFolder;

  /// The folders this import made, and those of them marked batches.
  final Set<String> _made = <String>{};
  final Set<String> _batches = <String>{};

  /// Tag ids by their names in lower case.
  final Map<String, String> _tags = <String, String>{};

  /// The ids codes have here, by their ids in the file.
  final Map<String, String> ids = <String, String>{};

  int added = 0;
  int skipped = 0;

  /// The folder called [name], ignoring case; made when there is none,
  /// as a saved batch when [batch]. A folder this import made becomes a
  /// batch once a code of a batch goes into it; one there before stays as
  /// it is.
  Future<String?> folder(String? name, {bool batch = false}) async {
    final String clean = name?.trim() ?? '';
    if (clean.isEmpty) {
      return null;
    }
    final String key = clean.toLowerCase();
    if (_folders[key] case final String id) {
      if (batch && _made.contains(id) && _batches.add(id)) {
        await (_db.update(_db.folders)
              ..where(($FoldersTable f) => f.id.equals(id)))
            .write(const FoldersCompanion(batch: Value<bool>(true)));
      }
      return id;
    }
    final DateTime now = _db.now();
    final String id = _db.newId();
    await _db
        .into(_db.folders)
        .insert(
          FoldersCompanion.insert(
            id: id,
            createdAt: now,
            updatedAt: now,
            name: clean,
            position: Value<int>(++_lastFolder),
            batch: Value<bool>(batch),
          ),
        );
    _made.add(id);
    if (batch) {
      _batches.add(id);
    }
    return _folders[key] = id;
  }

  /// The tag called [name], ignoring case; made when there is none.
  Future<String?> tag(String name) async {
    final String clean = name.trim();
    if (clean.isEmpty) {
      return null;
    }
    final String key = clean.toLowerCase();
    return _tags[key] ??= (await _history.tag(clean)).id;
  }

  /// Puts [code] in, unless History has it.
  Future<void> put(TransferCode code) async {
    final String? same = await _same(code);
    if (same != null) {
      skipped++;
      if (code.id case final String id) {
        ids[id] = same;
      }
      return;
    }
    final DateTime now = _db.now();
    final String id = _db.newId();
    await _db
        .into(_db.codes)
        .insert(
          CodesCompanion.insert(
            id: id,
            createdAt: code.createdAt ?? now,
            updatedAt: now,
            origin: code.origin,
            format: code.format,
            payload: Value<String>(code.payload),
            bytes: Value<Uint8List?>(code.bytes),
            kind: Value<String>(code.kind),
            title: Value<String>(code.title),
            favourite: Value<bool>(code.favourite),
            note: Value<String?>(code.note),
            folderId: Value<String?>(
              await folder(code.folder, batch: code.batch),
            ),
            sourceDetail: Value<String?>(code.sourceDetail),
            latitude: Value<double?>(code.latitude),
            longitude: Value<double?>(code.longitude),
            design: Value<String?>(code.design),
            picture: Value<Uint8List?>(pictures ? code.picture : null),
            details: Value<String?>(code.details),
          ),
        );
    final Set<String> tagIds = <String>{
      for (final String name in code.tags)
        if (await tag(name) case final String t) t,
    };
    for (final String tagId in tagIds) {
      await _db
          .into(_db.codeTags)
          .insert(
            CodeTagsCompanion.insert(
              codeId: id,
              tagId: tagId,
              createdAt: now,
              updatedAt: now,
            ),
          );
    }
    if (code.id case final String from) {
      ids[from] = id;
    }
    added++;
  }

  /// The id of the live code [code] is a copy of, if any.
  Future<String?> _same(TransferCode code) async {
    final DateTime? at = code.createdAt;
    if (at == null) {
      return (await _history.findSame(code.format, code.payload))?.id;
    }
    final CodeRow? row =
        await (_db.select(_db.codes)
              ..where(
                ($CodesTable c) =>
                    c.format.equals(code.format) &
                    c.payload.equals(code.payload) &
                    c.createdAt.equalsValue(at) &
                    c.deletedAt.isNull(),
              )
              ..limit(1))
            .getSingleOrNull();
    return row?.id;
  }
}
