import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:zxscanner/platform/location.dart';

/// The system's location as the plugin sees it.
class _FakeGeolocator extends GeolocatorPlatform {
  bool service = true;
  LocationPermission permission = LocationPermission.denied;
  LocationPermission answer = LocationPermission.whileInUse;
  Position? last;
  Exception? lastError;

  /// The fresh position; `null` never comes.
  Position? fresh;
  int requests = 0;
  int freshAsked = 0;

  @override
  Future<bool> isLocationServiceEnabled() async => service;

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<LocationPermission> requestPermission() async {
    requests++;
    return permission = answer;
  }

  @override
  Future<Position?> getLastKnownPosition({
    bool forceLocationManager = false,
  }) async {
    if (lastError case final Exception e) {
      throw e;
    }
    return last;
  }

  @override
  Future<Position> getCurrentPosition({LocationSettings? locationSettings}) {
    freshAsked++;
    return fresh == null
        ? Completer<Position>().future
        : Future<Position>.value(fresh);
  }
}

Position _at(double lat, double lon, Duration ago) => Position(
  latitude: lat,
  longitude: lon,
  timestamp: DateTime.now().subtract(ago),
  accuracy: 20,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
);

void main() {
  late _FakeGeolocator geo;
  final GeolocatorPlatform real = GeolocatorPlatform.instance;

  setUp(() => GeolocatorPlatform.instance = geo = _FakeGeolocator());
  tearDown(() => GeolocatorPlatform.instance = real);

  SystemLocation on(TargetPlatform platform, {bool isWeb = false}) =>
      SystemLocation(
        platform: platform,
        isWeb: isWeb,
        wait: const Duration(milliseconds: 50),
      );

  group('asking', () {
    test('asks once, for While In Use, and only when not decided', () async {
      final SystemLocation location = on(TargetPlatform.iOS);
      expect(await location.access(), LocationAccess.denied);
      expect(await location.ask(), LocationAccess.allowed);
      expect(geo.requests, 1);
      expect(await location.ask(), LocationAccess.allowed);
      expect(geo.requests, 1, reason: 'decided already');
    });

    test('refused for good is not asked again', () async {
      geo.permission = LocationPermission.deniedForever;
      expect(
        await on(TargetPlatform.android).ask(),
        LocationAccess.deniedForever,
      );
      expect(geo.requests, 0);
    });

    test('location services off say so before anything is asked', () async {
      geo.service = false;
      final SystemLocation location = on(TargetPlatform.android);
      expect(await location.ask(), LocationAccess.serviceOff);
      expect(await location.access(), LocationAccess.serviceOff);
      expect(geo.requests, 0);
    });

    test('Linux is allowed when GeoClue is there, else unavailable', () async {
      geo.permission = LocationPermission.unableToDetermine;
      final SystemLocation linux = on(TargetPlatform.linux);
      expect(await linux.ask(), LocationAccess.allowed);
      expect(await linux.access(), LocationAccess.allowed);
      expect(linux.canOpenSettings, isFalse);
      geo.lastError = Exception('no GeoClue');
      expect(await linux.ask(), LocationAccess.unavailable);
      expect(geo.requests, 0);
    });

    test('a browser without the Permissions API asks the position', () async {
      geo.permission = LocationPermission.unableToDetermine;
      final SystemLocation web = on(TargetPlatform.android, isWeb: true);
      expect(await web.ask(), LocationAccess.allowed);
      expect(geo.requests, 1);
      expect(web.canOpenSettings, isFalse);
    });
  });

  group('the place now', () {
    setUp(() => geo.permission = LocationPermission.whileInUse);

    test('a last known place from just now is taken as it is', () async {
      geo.last = _at(40.18, 44.51, const Duration(seconds: 20));
      expect(await on(TargetPlatform.iOS).current(), const Place(40.18, 44.51));
      expect(geo.freshAsked, 0);
    });

    test('else a fresh one', () async {
      geo
        ..last = _at(1, 1, const Duration(hours: 2))
        ..fresh = _at(40.18, 44.51, Duration.zero);
      expect(
        await on(TargetPlatform.android).current(),
        const Place(40.18, 44.51),
      );
      expect(geo.freshAsked, 1);
    });

    test('a fresh one that does not come in time gives the last known, '
        'when not too old', () async {
      geo.last = _at(40.18, 44.51, const Duration(minutes: 5));
      expect(
        await on(TargetPlatform.android).current(),
        const Place(40.18, 44.51),
      );
      geo.last = _at(40.18, 44.51, const Duration(hours: 1));
      expect(await on(TargetPlatform.android).current(), isNull);
    });

    test('a browser asks for a fresh one only', () async {
      geo.fresh = _at(40.18, 44.51, Duration.zero);
      geo.lastError = Exception('getLastKnownPosition');
      expect(
        await on(TargetPlatform.android, isWeb: true).current(),
        const Place(40.18, 44.51),
      );
    });
  });
}
