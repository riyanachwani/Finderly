import 'package:finderly/utils/geo.dart';

/// A place the user chose to search around: a city, an area or a pin.
class PickedLocation {
  const PickedLocation({required this.label, required this.point, this.detail});

  /// Short name, e.g. "Vijay Nagar".
  final String label;

  /// Wider context, e.g. "Indore, Madhya Pradesh".
  final String? detail;
  final GeoPoint point;

  Map<String, dynamic> toJson() => {
        'label': label,
        if (detail != null) 'detail': detail,
        'point': point.toJson(),
      };

  static PickedLocation? fromJson(Object? json) {
    if (json is! Map) return null;
    final label = json['label'];
    final point = json['point'];
    if (label is! String || point is! Map) return null;
    return PickedLocation(
      label: label,
      detail: json['detail'] as String?,
      point: GeoPoint.fromJson(Map<String, dynamic>.from(point)),
    );
  }

  /// Two picks within 150 m of each other count as the same spot.
  bool sameSpotAs(PickedLocation other) =>
      Geo.distanceMeters(point, other.point) < 150;
}

/// Well-known city centres offered as one-tap starting points.
class PopularCities {
  PopularCities._();

  static const all = [
    PickedLocation(label: 'Indore', detail: 'Madhya Pradesh', point: GeoPoint(22.7196, 75.8577)),
    PickedLocation(label: 'Bhopal', detail: 'Madhya Pradesh', point: GeoPoint(23.2599, 77.4126)),
    PickedLocation(label: 'Mumbai', detail: 'Maharashtra', point: GeoPoint(19.0760, 72.8777)),
    PickedLocation(label: 'Pune', detail: 'Maharashtra', point: GeoPoint(18.5204, 73.8567)),
    PickedLocation(label: 'Delhi', detail: 'National Capital Territory', point: GeoPoint(28.6139, 77.2090)),
    PickedLocation(label: 'Bengaluru', detail: 'Karnataka', point: GeoPoint(12.9716, 77.5946)),
    PickedLocation(label: 'Hyderabad', detail: 'Telangana', point: GeoPoint(17.3850, 78.4867)),
    PickedLocation(label: 'Jaipur', detail: 'Rajasthan', point: GeoPoint(26.9124, 75.7873)),
    PickedLocation(label: 'Ahmedabad', detail: 'Gujarat', point: GeoPoint(23.0225, 72.5714)),
    PickedLocation(label: 'Chennai', detail: 'Tamil Nadu', point: GeoPoint(13.0827, 80.2707)),
    PickedLocation(label: 'Kolkata', detail: 'West Bengal', point: GeoPoint(22.5726, 88.3639)),
    PickedLocation(label: 'Goa', detail: 'Panaji', point: GeoPoint(15.4909, 73.8278)),
  ];
}
