import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../data/db/database.dart';
import '../../data/providers.dart';
import '../../data/settings.dart';

/// The folder used as the guest list in check-in; `null` until one is
/// picked. Kept between launches.
final NotifierProvider<CheckInListNotifier, String?> checkInListProvider =
    NotifierProvider<CheckInListNotifier, String?>(CheckInListNotifier.new);

/// Holds the folder of the check-in list.
class CheckInListNotifier extends StoredNotifier<String?> {
  CheckInListNotifier() : super('checkin.list', null);

  @override
  String? decode(Object json) => switch (json) {
    final String id when id.isNotEmpty => id,
    _ => null,
  };

  @override
  Object encode(String? value) => value ?? '';

  /// Uses the folder [id] as the list.
  void choose(String id) => save(id);
}

/// This device's id for check-ins, made once and kept: it tells "on this
/// device" from "on another device" when lists sync.
final Provider<String> deviceIdProvider = Provider<String>((Ref ref) {
  final SettingsStore store = ref.watch(settingsStoreProvider);
  if (store['device.id'] case final String id when id.isNotEmpty) {
    return id;
  }
  final String id = const Uuid().v4();
  store.write('device.id', id);
  return id;
});

/// The name of the check-in list, `null` without one (or once its folder
/// is gone).
final StreamProvider<String?> checkInListNameProvider =
    StreamProvider.autoDispose<String?>((Ref ref) {
      final String? id = ref.watch(checkInListProvider);
      if (id == null) {
        return Stream<String?>.value(null);
      }
      return ref
          .watch(historyProvider)
          .watchFolders()
          .map(
            (List<FolderRow> folders) =>
                folders.where((FolderRow f) => f.id == id).firstOrNull?.name,
          );
    });
