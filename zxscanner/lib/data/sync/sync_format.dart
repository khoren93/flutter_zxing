import 'dart:convert';

import 'package:flutter/foundation.dart';

/// Why a sync did not finish.
enum SyncProblem {
  /// This build has no client id (or iCloud container) for the place.
  notSetUp,

  /// The account must be signed in again.
  signedOut,

  /// The system's store for secrets (a keychain, a keyring) could not keep
  /// or give the sign-in: the user must sign in again once it works.
  secretStore,

  /// The place could not be reached.
  offline,

  /// The user's storage is full.
  full,

  /// Another device wrote a newer format: this app must be updated.
  tooNew,

  /// Some rows point at rows no device has sent yet; a later sync finishes.
  incomplete,

  /// Anything else.
  failed,
}

/// A sync that stopped for [problem].
class SyncException implements Exception {
  const SyncException(this.problem, [this.detail]);

  final SyncProblem problem;

  /// For logs only; never shown.
  final String? detail;

  @override
  String toString() => 'SyncException(${problem.name}, $detail)';
}

/// The version of [SyncChangeset]'s JSON this app writes and the newest it
/// reads. Raise it when the meaning of a field changes; a device that meets
/// a newer version stops with [SyncProblem.tooNew] instead of guessing.
const int syncFormatVersion = 1;

/// The name of a changeset file in the user's storage. Everything a device
/// needs to pick files is in the name, so a sync lists the folder and reads
/// only the files it has not applied yet:
/// `zxs1.<device>.<seq>.<full|delta>.<platform>.json`.
@immutable
final class SyncFileName {
  const SyncFileName({
    required this.device,
    required this.seq,
    required this.full,
    required this.platform,
  });

  /// The device that wrote it: the id kept under `device.id`.
  final String device;

  /// Counts up per device.
  final int seq;

  /// A snapshot of every row the device had, which stands for all its
  /// earlier files; otherwise the rows changed since its previous file.
  final bool full;

  /// The kind of system (`ios`, `android`, `web`…), to name the device in
  /// the list of devices.
  final String platform;

  static final RegExp _pattern = RegExp(
    r'^zxs1\.([A-Za-z0-9-]+)\.(\d{1,12})\.(full|delta)\.([a-z]+)\.json$',
  );

  /// The parts of [name], or `null` for a file that is not a changeset.
  static SyncFileName? parse(String name) {
    final RegExpMatch? m = _pattern.firstMatch(name);
    if (m == null) {
      return null;
    }
    return SyncFileName(
      device: m[1]!,
      seq: int.parse(m[2]!),
      full: m[3] == 'full',
      platform: m[4]!,
    );
  }

  /// The file name; the number is padded so names sort in order.
  String get name =>
      'zxs1.$device.${seq.toString().padLeft(8, '0')}.'
      '${full ? 'full' : 'delta'}.$platform.json';
}

/// The rows a device sends in one file, by table (`codes`, `folders`…),
/// each row as the JSON of its drift data class.
typedef SyncRows = Map<String, List<Map<String, Object?>>>;

/// One file of sync: versioned JSON with the rows of one device.
///
/// ```json
/// {"format": "zxscanner-sync", "version": 1, "device": "…", "platform":
///  "ios", "seq": 3, "full": false, "at": 1765400000000,
///  "rows": {"codes": [{"id": "…", "updatedAt": 1765400000000, …}], …}}
/// ```
///
/// Times are milliseconds since the epoch in UTC and bytes are base64.
@immutable
final class SyncChangeset {
  const SyncChangeset({
    required this.device,
    required this.platform,
    required this.seq,
    required this.full,
    required this.at,
    required this.rows,
  });

  final String device;
  final String platform;
  final int seq;
  final bool full;

  /// When it was written.
  final DateTime at;

  final SyncRows rows;

  /// How many rows it holds.
  int get count => rows.values.fold(
    0,
    (int sum, List<Map<String, Object?>> list) => sum + list.length,
  );

  /// The name of its file.
  SyncFileName get fileName =>
      SyncFileName(device: device, seq: seq, full: full, platform: platform);

  String encode() => jsonEncode(<String, Object?>{
    'format': 'zxscanner-sync',
    'version': syncFormatVersion,
    'device': device,
    'platform': platform,
    'seq': seq,
    'full': full,
    'at': at.toUtc().millisecondsSinceEpoch,
    'rows': rows,
  });

  /// Reads a file; throws [SyncException] with [SyncProblem.tooNew] for a
  /// newer version and [FormatException] for anything else it cannot read.
  static SyncChangeset decode(String text) {
    final Object? json = jsonDecode(text);
    if (json is! Map<String, Object?> || json['format'] != 'zxscanner-sync') {
      throw const FormatException('Not a ZXScanner sync file');
    }
    final Object? version = json['version'];
    if (version is! int || version < 1) {
      throw const FormatException('No version');
    }
    if (version > syncFormatVersion) {
      throw SyncException(SyncProblem.tooNew, 'version $version');
    }
    final Object? rows = json['rows'];
    if (rows is! Map<String, Object?>) {
      throw const FormatException('No rows');
    }
    final (Object? device, Object? seq, Object? at) = (
      json['device'],
      json['seq'],
      json['at'],
    );
    if (device is! String || seq is! int || at is! int) {
      // Broken, not newer: the engine skips it rather than failing on it.
      throw const FormatException('No device, number or time');
    }
    return SyncChangeset(
      device: device,
      platform: switch (json['platform']) {
        final String p => p,
        _ => 'unknown',
      },
      seq: seq,
      full: json['full'] == true,
      at: DateTime.fromMillisecondsSinceEpoch(at, isUtc: true),
      rows: <String, List<Map<String, Object?>>>{
        for (final MapEntry<String, Object?> table in rows.entries)
          if (table.value is List)
            table.key: <Map<String, Object?>>[
              for (final Object? row in table.value! as List<Object?>)
                if (row is Map<String, Object?>) row,
            ],
      },
    );
  }
}
