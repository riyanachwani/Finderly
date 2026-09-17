import 'dart:math' as math;

/// A latitude and longitude pair in decimal degrees.
class GeoPoint {
  const GeoPoint(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  bool get isValid =>
      latitude >= -90 && latitude <= 90 && longitude >= -180 && longitude <= 180;

  Map<String, double> toJson() => {'lat': latitude, 'lon': longitude};

  factory GeoPoint.fromJson(Map<String, dynamic> json) => GeoPoint(
        (json['lat'] as num).toDouble(),
        (json['lon'] as num).toDouble(),
      );

  @override
  bool operator ==(Object other) =>
      other is GeoPoint &&
      other.latitude == latitude &&
      other.longitude == longitude;

  @override
  int get hashCode => Object.hash(latitude, longitude);

  @override
  String toString() =>
      '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';
}

/// Distance and formatting helpers.
class Geo {
  Geo._();

  static const _earthRadiusMeters = 6371000.0;

  /// Great-circle distance in metres between [a] and [b] (haversine).
  static double distanceMeters(GeoPoint a, GeoPoint b) {
    final dLat = _rad(b.latitude - a.latitude);
    final dLon = _rad(b.longitude - a.longitude);
    final lat1 = _rad(a.latitude);
    final lat2 = _rad(b.latitude);
    final h = math.pow(math.sin(dLat / 2), 2) +
        math.cos(lat1) * math.cos(lat2) * math.pow(math.sin(dLon / 2), 2);
    return 2 * _earthRadiusMeters * math.asin(math.min(1, math.sqrt(h)));
  }

  /// Short, human distance: "350 m", "1.2 km", "14 km". Anything closer
  /// than 10 m reads "10 m".
  static String formatDistance(double meters) {
    if (meters < 1000) {
      // Never show "0 m": GPS is not that precise.
      final rounded = math.max(10, (meters / 10).round() * 10);
      return '$rounded m';
    }
    final km = meters / 1000;
    return km < 10 ? '${km.toStringAsFixed(1)} km' : '${km.round()} km';
  }

  /// Rough walking time at 4.8 km/h: "6 min walk", "1 h 10 min walk".
  static String walkingTime(double meters) {
    final minutes = (meters / 80).ceil().clamp(1, 100000);
    if (minutes < 60) return '$minutes min walk';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0 ? '$h h walk' : '$h h $m min walk';
  }

  static double _rad(double degrees) => degrees * math.pi / 180;
}
