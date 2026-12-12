import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/settings.dart';

/// The features that ask a service on the internet (Settings › Online
/// features, board ZxsSettingsOnline). Each is off until the user turns it
/// on; ZXScanner has no servers of its own.
enum OnlineFeature {
  /// Checks a link with Google Safe Browsing before it opens.
  safeBrowsing,

  /// Follows short links (bit.ly and the like) without opening them.
  shortLinks,

  /// Product facts by barcode (Open Food Facts, then Open Beauty Facts).
  products,

  /// Book facts by ISBN (Open Library, then Google Books).
  books,

  /// Vehicle facts by VIN (NHTSA vPIC).
  vehicles,
}

/// Which [OnlineFeature]s are on.
@immutable
final class OnlineFeatures {
  const OnlineFeatures([this.on = const <OnlineFeature>{}]);

  /// The features turned on; none by default.
  final Set<OnlineFeature> on;

  /// Whether [feature] may go online.
  bool allows(OnlineFeature feature) => on.contains(feature);

  @override
  bool operator ==(Object other) =>
      other is OnlineFeatures && setEquals(other.on, on);

  @override
  int get hashCode => Object.hashAllUnordered(on);
}

/// The online features turned on. Code that would go online checks
/// `ref.watch(onlineFeaturesProvider).allows(...)` first. Kept between
/// launches.
final NotifierProvider<OnlineFeaturesNotifier, OnlineFeatures>
onlineFeaturesProvider =
    NotifierProvider<OnlineFeaturesNotifier, OnlineFeatures>(
      OnlineFeaturesNotifier.new,
    );

/// Holds the [OnlineFeatures].
class OnlineFeaturesNotifier extends StoredNotifier<OnlineFeatures> {
  OnlineFeaturesNotifier() : super('online', const OnlineFeatures());

  @override
  OnlineFeatures decode(Object json) => OnlineFeatures(<OnlineFeature>{
    for (final Object? name in json as List<Object?>)
      // A feature a later version removed is left out.
      if (OnlineFeature.values.asNameMap()[name] case final OnlineFeature f) f,
  });

  @override
  Object encode(OnlineFeatures value) => <String>[
    for (final OnlineFeature f in value.on) f.name,
  ];

  /// Turns [feature] on or off.
  void set(OnlineFeature feature, {required bool on}) => save(
    OnlineFeatures(<OnlineFeature>{
      ...state.on.where((OnlineFeature f) => f != feature),
      if (on) feature,
    }),
  );
}
