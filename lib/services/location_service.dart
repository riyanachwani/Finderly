import 'dart:async';

import 'package:finderly/utils/geo.dart';
import 'package:geolocator/geolocator.dart';

/// Why the current position could not be read.
enum LocationIssue {
  /// Location services (GPS) are switched off on the device.
  serviceDisabled,

  /// The user declined the permission prompt; asking again is allowed.
  denied,

  /// The permission was declined permanently; only Settings can fix it.
  deniedForever,

  /// The position could not be read in time or the platform failed.
  unavailable,
}

class LocationException implements Exception {
  const LocationException(this.issue);
  final LocationIssue issue;

  String get message => switch (issue) {
        LocationIssue.serviceDisabled =>
          'Location is turned off. Turn it on to see places around you.',
        LocationIssue.denied =>
          'Finderly needs your location to show what is nearby.',
        LocationIssue.deniedForever =>
          'Location access is blocked. Allow it for Finderly in Settings.',
        LocationIssue.unavailable =>
          'We could not find your location. Try again or set it by hand.',
      };

  @override
  String toString() => 'LocationException($issue)';
}

/// Reads the device position. Kept behind an interface so screens and tests
/// can use a fixed location.
abstract class LocationService {
  Future<GeoPoint> currentPosition();
  Future<void> openSettings();
}

class GeolocatorLocationService implements LocationService {
  GeolocatorLocationService({this.timeout = const Duration(seconds: 15)});

  final Duration timeout;

  @override
  Future<GeoPoint> currentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationException(LocationIssue.serviceDisabled);
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const LocationException(LocationIssue.denied);
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationException(LocationIssue.deniedForever);
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: timeout,
        ),
      );
      return GeoPoint(position.latitude, position.longitude);
    } on TimeoutException {
      final last = await Geolocator.getLastKnownPosition();
      if (last != null) return GeoPoint(last.latitude, last.longitude);
      throw const LocationException(LocationIssue.unavailable);
    } catch (_) {
      throw const LocationException(LocationIssue.unavailable);
    }
  }

  @override
  Future<void> openSettings() async {
    await Geolocator.openAppSettings();
  }
}
