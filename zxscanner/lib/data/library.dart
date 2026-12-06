import 'package:drift/drift.dart';

import 'db/database.dart';

/// The user's own Create styles and My codes.
class LibraryRepository {
  LibraryRepository(this._db);

  final AppDatabase _db;

  // -------------------------------------------------------------------------
  // Style presets.

  /// A new style at the end of the list; [style] is JSON.
  Future<StylePresetRow> addPreset(String name, String style) async {
    final DateTime now = _db.now();
    final int last = await _last(_db.stylePresets, _db.stylePresets.position);
    return _db
        .into(_db.stylePresets)
        .insertReturning(
          StylePresetsCompanion.insert(
            id: _db.newId(),
            createdAt: now,
            updatedAt: now,
            name: name,
            style: style,
            position: Value<int>(last + 1),
          ),
        );
  }

  /// The live styles in their order.
  Stream<List<StylePresetRow>> watchPresets() =>
      (_db.select(_db.stylePresets)
            ..where(($StylePresetsTable p) => p.deletedAt.isNull())
            ..orderBy(<OrderClauseGenerator<$StylePresetsTable>>[
              ($StylePresetsTable p) => OrderingTerm.asc(p.position),
            ]))
          .watch();

  /// Renames the style [id] or changes it.
  Future<void> editPreset(String id, {String? name, String? style}) async {
    await (_db.update(_db.stylePresets)..where(
          ($StylePresetsTable p) => p.id.equals(id) & p.deletedAt.isNull(),
        ))
        .write(
          StylePresetsCompanion(
            name: Value<String>.absentIfNull(name),
            style: Value<String>.absentIfNull(style),
            updatedAt: Value<DateTime>(_db.now()),
          ),
        );
  }

  /// Marks the style [id] deleted.
  Future<void> deletePreset(String id) async {
    final DateTime now = _db.now();
    await (_db.update(
      _db.stylePresets,
    )..where(($StylePresetsTable p) => p.id.equals(id))).write(
      StylePresetsCompanion(
        deletedAt: Value<DateTime?>(now),
        updatedAt: Value<DateTime>(now),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // My codes.

  /// Adds the code [codeId] to My codes, at the end; the same code is added
  /// once.
  Future<MyCodeRow> addMyCode(String codeId) async {
    final MyCodeRow? found =
        await (_db.select(_db.myCodes)..where(
              ($MyCodesTable m) =>
                  m.codeId.equals(codeId) & m.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    if (found != null) {
      return found;
    }
    final DateTime now = _db.now();
    final int last = await _last(_db.myCodes, _db.myCodes.position);
    return _db
        .into(_db.myCodes)
        .insertReturning(
          MyCodesCompanion.insert(
            id: _db.newId(),
            createdAt: now,
            updatedAt: now,
            codeId: codeId,
            position: Value<int>(last + 1),
          ),
        );
  }

  /// My codes in their order, with their codes.
  Stream<List<(MyCodeRow, CodeRow)>> watchMyCodes() {
    final JoinedSelectStatement<HasResultSet, dynamic> query =
        _db.select(_db.myCodes).join(<Join<HasResultSet, dynamic>>[
            innerJoin(
              _db.codes,
              _db.codes.id.equalsExp(_db.myCodes.codeId) &
                  _db.codes.deletedAt.isNull(),
            ),
          ])
          ..where(_db.myCodes.deletedAt.isNull())
          ..orderBy(<OrderingTerm>[OrderingTerm.asc(_db.myCodes.position)]);
    return query
        .map(
          (TypedResult row) =>
              (row.readTable(_db.myCodes), row.readTable(_db.codes)),
        )
        .watch();
  }

  /// Puts My codes in the order of [ids].
  Future<void> reorderMyCodes(List<String> ids) => _db.transaction(() async {
    final DateTime now = _db.now();
    for (int i = 0; i < ids.length; i++) {
      await (_db.update(
        _db.myCodes,
      )..where(($MyCodesTable m) => m.id.equals(ids[i]))).write(
        MyCodesCompanion(
          position: Value<int>(i),
          updatedAt: Value<DateTime>(now),
        ),
      );
    }
  });

  /// Takes [id] out of My codes; the code stays in History.
  Future<void> removeMyCode(String id) async {
    final DateTime now = _db.now();
    await (_db.update(
      _db.myCodes,
    )..where(($MyCodesTable m) => m.id.equals(id))).write(
      MyCodesCompanion(
        deletedAt: Value<DateTime?>(now),
        updatedAt: Value<DateTime>(now),
      ),
    );
  }

  Future<int> _last(TableInfo<Table, dynamic> table, Column<int> column) async {
    final Expression<int> max = column.max();
    final TypedResult row = await (_db.selectOnly(
      table,
    )..addColumns(<Expression<Object>>[max])).getSingle();
    return row.read(max) ?? -1;
  }
}
