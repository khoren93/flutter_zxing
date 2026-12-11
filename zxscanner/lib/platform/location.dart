import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A place on Earth, in degrees.
@immutable
final class Place {
  const Place(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  @override
  bool operator ==(Object other) =>
      other is Place &&
      other.latitude == latitude &&
      other.longitude == longitude;

  @override
  int get hashCode => Object.hash(latitude, longitude);
}

/// Where the device is, for the place of a scan. Asked only when Place is
/// on in Settings.
///
/// The geolocation plugin is not added yet: this one knows no place, so no
/// code gets one. Tests put a fake in its place.
class Location {
  const Location();

  /// Where the device is now, or `null` when it is not known or not
  /// allowed.
  Future<Place?> current() async => null;
}

/// The app's [Location]; tests override it.
final Provider<Location> locationProvider = Provider<Location>(
  (Ref ref) => const Location(),
);
