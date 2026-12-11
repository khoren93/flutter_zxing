import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/history.dart';
import '../../data/providers.dart';
import '../../data/settings.dart';
import 'sync.dart';

/// How long History keeps a code.
enum Retention {
  forever(null),
  year(Duration(days: 365)),
  months3(Duration(days: 91)),
  month(Duration(days: 30)),
  week(Duration(days: 7));

  const Retention(this.age);

  /// The age at which a code goes; `null` keeps codes forever.
  final Duration? age;
}

/// What History keeps (Settings › Privacy, board ZxsSettingsPrivacy).
@immutable
final class PrivacySettings {
  const PrivacySettings({
    this.keep = Retention.forever,
    this.images = true,
    this.place = false,
  });

  /// How long codes stay in History.
  final Retention keep;

  /// Pictures of the codes are kept with them: the code alone as it was
  /// scanned (`code_picture.dart`), never what was around it.
  final bool images;

  /// Where a code was scanned is kept with it; off by default. The location
  /// is asked for only when this is on.
  final bool place;

  PrivacySettings copyWith({Retention? keep, bool? images, bool? place}) =>
      PrivacySettings(
        keep: keep ?? this.keep,
        images: images ?? this.images,
        place: place ?? this.place,
      );

  @override
  bool operator ==(Object other) =>
      other is PrivacySettings &&
      other.keep == keep &&
      other.images == images &&
      other.place == place;

  @override
  int get hashCode => Object.hash(keep, images, place);
}

/// What History keeps: how long ([PrivacySettings.keep]), pictures of the
/// codes ([PrivacySettings.images]) and the place
/// ([PrivacySettings.place]). History, the result page and the scanner read
/// it. Kept between launches.
final NotifierProvider<PrivacyNotifier, PrivacySettings> privacyProvider =
    NotifierProvider<PrivacyNotifier, PrivacySettings>(PrivacyNotifier.new);

/// Holds the [PrivacySettings] and applies the retention period.
class PrivacyNotifier extends StoredNotifier<PrivacySettings> {
  PrivacyNotifier() : super('privacy', const PrivacySettings());

  @override
  PrivacySettings decode(Object json) {
    final Map<String, Object?> map = (json as Map<Object?, Object?>)
        .cast<String, Object?>();
    const PrivacySettings d = PrivacySettings();
    return PrivacySettings(
      keep: Retention.values.asNameMap()[map['keep']] ?? d.keep,
      images: readBool(map, 'images', d.images),
      place: readBool(map, 'place', d.place),
    );
  }

  @override
  Object encode(PrivacySettings value) => <String, Object?>{
    'keep': value.keep.name,
    'images': value.images,
    'place': value.place,
  };

  /// Keeps codes for [keep]; older ones go at once.
  Future<void> setKeep(Retention keep) {
    save(state.copyWith(keep: keep));
    return sweep();
  }

  /// Keeps pictures of the codes or not; off deletes those kept.
  Future<void> setImages(bool on) async {
    save(state.copyWith(images: on));
    if (!on) {
      await ref.read(historyProvider).deletePictures();
    }
  }

  /// Keeps the place of each scan or not.
  void setPlace(bool on) => save(state.copyWith(place: on));

  /// Deletes the codes older than the retention period; at launch and when
  /// the period changes; never while sync is on. Returns how many went.
  Future<int> sweep() async {
    // The database's clock, which tests set.
    final DateTime now = ref.read(databaseProvider).now();
    final HistoryRepository history = ref.read(historyProvider);
    // Codes deleted a day ago or more are past any Undo: their content goes.
    await history.purgeDeletedBefore(now.subtract(const Duration(days: 1)));
    final Duration? age = state.keep.age;
    // While sync is on, History is kept until the user deletes codes: a
    // period here would delete them on every synced device.
    if (age == null || ref.read(syncProvider).on) {
      return 0;
    }
    return history.deleteOlderThan(now.subtract(age));
  }
}
