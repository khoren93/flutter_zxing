import 'dart:async';

import 'package:app_settings/app_settings.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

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

/// Whether the app may know where the device is.
enum LocationAccess {
  /// Allowed while the app is in use.
  allowed,

  /// Not asked yet, or refused once: asking again shows the system's
  /// question.
  denied,

  /// Refused for good: only the system's settings can allow it.
  deniedForever,

  /// Location services are off on the whole device.
  serviceOff,

  /// This device cannot tell where it is: no location service at all.
  unavailable,
}

/// Where the device is, for the place of a scan. Used only while Save the
/// place is on in Settings; the system's question is shown only when the
/// user turns it on ([ask]), never by a scan.
///
/// This one knows no place and cannot ask; [SystemLocation] is the real
/// one, and tests put a fake in its place.
class Location {
  const Location();

  /// Whether [openSettings] can show the system's settings.
  bool get canOpenSettings => false;

  /// Whether the app may know where the device is, without asking.
  Future<LocationAccess> access() async => LocationAccess.unavailable;

  /// Asks the user, once, to allow the location while the app is in use;
  /// answers at once when that was decided before.
  Future<LocationAccess> ask() async => LocationAccess.unavailable;

  /// Where the device is now, or `null` when it is not known in time or
  /// not allowed. Never asks.
  Future<Place?> current() async => null;

  /// The system's settings where [why] is put right: the app's location
  /// access, or location services when they are off.
  Future<void> openSettings(LocationAccess why) async {}
}

/// The system's location through geolocator: Core Location on Apple
/// devices, the fused location provider on Android, the browser's
/// geolocation, Windows location and GeoClue on Linux.
class SystemLocation extends Location {
  const SystemLocation({
    required this.platform,
    required this.isWeb,
    this.wait = const Duration(seconds: 3),
  });

  /// The system for the current device.
  factory SystemLocation.current() =>
      SystemLocation(platform: defaultTargetPlatform, isWeb: kIsWeb);

  final TargetPlatform platform;
  final bool isWeb;

  /// How long a scan waits for a fresh position before it takes the last
  /// known one or none. The code is in History meanwhile: only its place
  /// comes later.
  final Duration wait;

  /// A last known position this recent is taken as it is.
  static const Duration recent = Duration(minutes: 1);

  /// A last known position up to this old is taken when no fresh one comes
  /// in time.
  static const Duration stale = Duration(minutes: 10);

  bool get _linux => !isWeb && platform == TargetPlatform.linux;

  /// Linux has no settings page the app can open everywhere, and a browser
  /// keeps the site's permissions in its own settings.
  @override
  bool get canOpenSettings => !isWeb && !_linux;

  @override
  Future<LocationAccess> access() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return LocationAccess.serviceOff;
      }
      return _of(await Geolocator.checkPermission());
    } on Object {
      return LocationAccess.unavailable;
    }
  }

  @override
  Future<LocationAccess> ask() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return LocationAccess.serviceOff;
      }
      if (_linux) {
        // GeoClue has no question to ask beforehand: the desktop's agent
        // decides at each request. A client tells whether GeoClue is there.
        await Geolocator.getLastKnownPosition();
        return LocationAccess.allowed;
      }
      LocationPermission permission = await Geolocator.checkPermission();
      // A browser without the Permissions API tells only when asked.
      if (permission == LocationPermission.denied ||
          (isWeb && permission == LocationPermission.unableToDetermine)) {
        // When In Use: the Info.plist has only that purpose string, and
        // Android declares no background location.
        permission = await Geolocator.requestPermission();
      }
      return _of(permission);
    } on Object {
      return LocationAccess.unavailable;
    }
  }

  @override
  Future<Place?> current() async {
    final DateTime now = DateTime.now();
    Position? last;
    // Browsers keep no last known position.
    if (!isWeb) {
      try {
        last = await Geolocator.getLastKnownPosition();
      } on Object {
        last = null;
      }
    }
    bool within(Position p, Duration age) =>
        now.difference(p.timestamp).abs() <= age;
    if (last != null && within(last, recent)) {
      return Place(last.latitude, last.longitude);
    }
    try {
      final Position fresh = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(timeLimit: wait),
      ).timeout(wait);
      return Place(fresh.latitude, fresh.longitude);
    } on Object {
      return last != null && within(last, stale)
          ? Place(last.latitude, last.longitude)
          : null;
    }
  }

  @override
  Future<void> openSettings(LocationAccess why) async {
    if (!canOpenSettings) {
      return;
    }
    try {
      if (platform == TargetPlatform.macOS) {
        // Privacy & Security › Location Services, where both are set.
        await AppSettings.openAppSettings(type: AppSettingsType.location);
      } else if (why == LocationAccess.serviceOff) {
        await Geolocator.openLocationSettings();
      } else {
        // The app's page (Android, iOS) or Location privacy (Windows).
        await Geolocator.openAppSettings();
      }
    } on Object {
      // No settings to show: the message already says where to look.
    }
  }

  LocationAccess _of(LocationPermission permission) => switch (permission) {
    LocationPermission.whileInUse ||
    LocationPermission.always => LocationAccess.allowed,
    LocationPermission.denied => LocationAccess.denied,
    LocationPermission.deniedForever => LocationAccess.deniedForever,
    // GeoClue (Linux) decides at each request; a browser without the
    // Permissions API answers when a position is asked for.
    LocationPermission.unableToDetermine =>
      _linux || isWeb ? LocationAccess.allowed : LocationAccess.unavailable,
  };
}

/// The app's [Location]; tests override it.
final Provider<Location> locationProvider = Provider<Location>(
  (Ref ref) => SystemLocation.current(),
);
