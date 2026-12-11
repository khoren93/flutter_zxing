import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import 'db/database.dart';

/// What the list says about a code at the door.
enum CheckInKind {
  /// On the list and not in yet: let in.
  admitted,

  /// On the list, already let in.
  already,

  /// Not on the list.
  notOnList,
}

/// The answer for one code: its [kind], the [entry] of the list it matched,
/// the admission made ([admission], for Undo) and the one before
/// ([earlier], for "checked in before").
@immutable
final class CheckInVerdict {
  const CheckInVerdict(
    this.kind, {
    required this.payload,
    this.entry,
    this.admission,
    this.earlier,
  });

  final CheckInKind kind;

  /// What the code holds.
  final String payload;

  /// The code of the list it matched.
  final CodeRow? entry;

  /// The admission this check made; `null` when nobody was let in.
  final CheckInRow? admission;

  /// The first admission of this guest, when they were let in before.
  final CheckInRow? earlier;
}

/// How far a list is: guests in and guests on it.
typedef CheckInProgress = ({int done, int total});

/// Check-in at the door against a folder of History as the guest list.
/// A guest is a code of the folder, one per text; letting them in writes a
/// row to `check_ins`, and Undo marks it deleted, so sync can carry both.
class CheckInRepository {
  CheckInRepository(this._db);

  final AppDatabase _db;

  /// The guests of [folderId]: the folder's codes, the first of each text.
  Future<Map<String, CodeRow>> _guests(String folderId) async {
    final List<CodeRow> rows =
        await (_db.select(_db.codes)
              ..where(
                ($CodesTable c) =>
                    c.folderId.equals(folderId) &
                    c.deletedAt.isNull() &
                    c.payload.equals('').not(),
              )
              ..orderBy(<OrderClauseGenerator<$CodesTable>>[
                ($CodesTable c) => OrderingTerm(expression: c.createdAt),
              ]))
            .get();
    final Map<String, CodeRow> guests = <String, CodeRow>{};
    for (final CodeRow row in rows) {
      guests.putIfAbsent(row.payload.trim(), () => row);
    }
    return guests;
  }

  /// The admissions of [folderId] still standing, the first first.
  Future<List<CheckInRow>> admissions(String folderId) =>
      (_db.select(_db.checkIns)
            ..where(
              ($CheckInsTable c) =>
                  c.folderId.equals(folderId) & c.deletedAt.isNull(),
            )
            ..orderBy(<OrderClauseGenerator<$CheckInsTable>>[
              ($CheckInsTable c) => OrderingTerm(expression: c.createdAt),
            ]))
          .get();

  /// Checks [payload] against the list [folderId] and lets the guest in
  /// when they are on it and not in yet. [device] is this device's id.
  Future<CheckInVerdict> check(
    String folderId,
    String payload,
    String device,
  ) => _db.transaction(() async {
    final String text = payload.trim();
    final CodeRow? entry = (await _guests(folderId))[text];
    if (entry == null) {
      return CheckInVerdict(CheckInKind.notOnList, payload: text);
    }
    final CheckInRow? earlier = (await admissions(folderId))
        .where((CheckInRow r) => r.codeId == entry.id)
        .firstOrNull;
    if (earlier != null) {
      return CheckInVerdict(
        CheckInKind.already,
        payload: text,
        entry: entry,
        earlier: earlier,
      );
    }
    final CheckInRow admission = await _admit(
      folderId,
      text,
      entry.id,
      device,
      anyway: false,
    );
    return CheckInVerdict(
      CheckInKind.admitted,
      payload: text,
      entry: entry,
      admission: admission,
    );
  });

  /// Lets in the guest of [verdict] although the list said no.
  Future<CheckInRow> admitAnyway(
    String folderId,
    CheckInVerdict verdict,
    String device,
  ) => _admit(
    folderId,
    verdict.payload,
    verdict.entry?.id,
    device,
    anyway: true,
  );

  Future<CheckInRow> _admit(
    String folderId,
    String payload,
    String? codeId,
    String device, {
    required bool anyway,
  }) {
    final DateTime now = _db.now();
    return _db
        .into(_db.checkIns)
        .insertReturning(
          CheckInsCompanion.insert(
            id: _db.newId(),
            createdAt: now,
            updatedAt: now,
            folderId: folderId,
            codeId: Value<String?>(codeId),
            payload: payload,
            device: device,
            anyway: Value<bool>(anyway),
          ),
        );
  }

  /// Takes the admission [id] back.
  Future<void> undo(String id) async {
    final DateTime now = _db.now();
    await (_db.update(
      _db.checkIns,
    )..where(($CheckInsTable c) => c.id.equals(id))).write(
      CheckInsCompanion(
        deletedAt: Value<DateTime?>(now),
        updatedAt: Value<DateTime>(now),
      ),
    );
  }

  /// Guests in and guests on the list [folderId].
  Future<CheckInProgress> progress(String folderId) async {
    final Map<String, CodeRow> guests = await _guests(folderId);
    final Set<String> ids = <String>{
      for (final CodeRow g in guests.values) g.id,
    };
    final Set<String?> inside = <String?>{
      for (final CheckInRow r in await admissions(folderId)) r.codeId,
    };
    return (done: ids.where(inside.contains).length, total: ids.length);
  }
}
