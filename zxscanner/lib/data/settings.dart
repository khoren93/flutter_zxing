import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'db/database.dart';
import 'providers.dart';

/// The settings of this device, kept in the database's `settings` table:
/// one row a setting, its value as JSON.
///
/// The app reads every row once before its first frame ([load]), so each
/// setting has its value from the start: no theme or onboarding flashes by
/// on launch. Reads come from that copy; writes change it at once and reach
/// the database in the order they were made.
class SettingsStore {
  SettingsStore(this._db);

  final AppDatabase _db;
  final Map<String, Object?> _values = <String, Object?>{};
  Future<void> _writes = Future<void>.value();

  /// Reads every setting from the database. A value that is not JSON is
  /// left out, so its setting starts from its default.
  Future<void> load() async {
    final List<SettingRow> rows = await _db.select(_db.settingsEntries).get();
    for (final SettingRow row in rows) {
      try {
        _values[row.key] = jsonDecode(row.value);
      } on FormatException {
        continue;
      }
    }
  }

  /// The value of [key] as JSON (a map, list, string, number or bool), or
  /// `null` when it was never set.
  Object? operator [](String key) => _values[key];

  /// Sets [key] to [value], which must encode as JSON; `null` removes it.
  void write(String key, Object? value) {
    if (value == null) {
      _values.remove(key);
    } else {
      _values[key] = value;
    }
    final String? json = value == null ? null : jsonEncode(value);
    _queue(() async {
      if (json == null) {
        await _delete(key);
      } else {
        await _db
            .into(_db.settingsEntries)
            .insertOnConflictUpdate(
              SettingsEntriesCompanion.insert(key: key, value: json),
            );
      }
    });
  }

  /// Removes [key] and overwrites its old value in the database file with
  /// zeros, for a value that must not linger in the file's free pages.
  Future<void> erase(String key) {
    _values.remove(key);
    _queue(() async {
      await _db.customStatement('PRAGMA secure_delete = ON');
      try {
        await _delete(key);
      } finally {
        await _db.customStatement('PRAGMA secure_delete = OFF');
      }
    });
    return _writes;
  }

  Future<void> _delete(String key) => (_db.delete(
    _db.settingsEntries,
  )..where(($SettingsEntriesTable s) => s.key.equals(key))).go();

  void _queue(Future<void> Function() run) {
    _writes = _writes.then((_) async {
      try {
        await run();
      } on Object catch (e, stack) {
        // The setting still holds until the app closes.
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: e,
            stack: stack,
            library: 'zxscanner settings',
          ),
        );
      }
    });
  }

  /// Completes once every write made so far is in the database.
  Future<void> flush() => _writes;
}

/// The settings of this device; `main` loads them before the first frame.
final Provider<SettingsStore> settingsStoreProvider = Provider<SettingsStore>(
  (Ref ref) => SettingsStore(ref.watch(databaseProvider)),
);

/// A setting kept in the [SettingsStore] under its key: it starts from the
/// value saved there, or its fallback (for a setting never changed, or
/// saved in a form this version cannot read), and every change is saved.
abstract class StoredNotifier<T> extends Notifier<T> {
  StoredNotifier(this._key, this._fallback);

  final String _key;
  final T _fallback;

  /// The setting from its JSON; may throw for a value it cannot read.
  T decode(Object json);

  /// The setting as JSON.
  Object encode(T value);

  @override
  T build() {
    final Object? json = ref.watch(settingsStoreProvider)[_key];
    if (json == null) {
      return _fallback;
    }
    try {
      return decode(json);
    } on Object {
      return _fallback;
    }
  }

  /// Changes the setting to [value] and saves it.
  @protected
  void save(T value) {
    state = value;
    ref.read(settingsStoreProvider).write(_key, encode(value));
  }
}

/// The value named [name] of an enum's [values], for [StoredNotifier.decode].
T enumByName<T extends Enum>(List<T> values, Object json) =>
    values.byName(json as String);

/// A bool field of a stored map, or [fallback] when it is missing.
bool readBool(Map<String, Object?> map, String field, bool fallback) =>
    switch (map[field]) {
      final bool b => b,
      _ => fallback,
    };
