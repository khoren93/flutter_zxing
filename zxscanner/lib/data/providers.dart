import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'check_ins.dart';
import 'db/connection.dart';
import 'db/database.dart';
import 'history.dart';
import 'library.dart';
import 'transfer.dart';

/// The app's one database; tests override it with one in memory.
final Provider<AppDatabase> databaseProvider = Provider<AppDatabase>((Ref ref) {
  final AppDatabase db = AppDatabase(openAppDatabase());
  ref.onDispose(db.close);
  return db;
});

/// History: codes, folders, tags, search.
final Provider<HistoryRepository> historyProvider = Provider<HistoryRepository>(
  (Ref ref) => HistoryRepository(ref.watch(databaseProvider)),
);

/// Styles and My codes.
final Provider<LibraryRepository> libraryProvider = Provider<LibraryRepository>(
  (Ref ref) => LibraryRepository(ref.watch(databaseProvider)),
);

/// Check-in at the door against a folder as the list.
final Provider<CheckInRepository> checkInsProvider =
    Provider<CheckInRepository>(
      (Ref ref) => CheckInRepository(ref.watch(databaseProvider)),
    );

/// Export and import of History.
final Provider<TransferRepository> transferProvider =
    Provider<TransferRepository>(
      (Ref ref) => TransferRepository(ref.watch(databaseProvider)),
    );
