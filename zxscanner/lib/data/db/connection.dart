import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

/// The app's database file [name]: in the app's support folder on devices
/// and desktops, in OPFS or IndexedDB on the web.
///
/// The web needs `sqlite3.wasm` and `drift_worker.js` next to `index.html`;
/// `tool/web_db_assets.sh` downloads them. [onWebStorage] hears which
/// browser storage was chosen and what the browser lacks.
QueryExecutor openAppDatabase({
  String name = 'zxscanner',
  void Function(WasmDatabaseResult result)? onWebStorage,
}) => driftDatabase(
  name: name,
  // Android's scanner for other apps runs a second Flutter engine in the
  // same process: both use one connection, so each sees the other's
  // changes and they never write at once.
  native: const DriftNativeOptions(shareAcrossIsolates: true),
  web: DriftWebOptions(
    sqlite3Wasm: Uri.parse('sqlite3.wasm'),
    driftWorker: Uri.parse('drift_worker.js'),
    onResult: onWebStorage,
  ),
);
