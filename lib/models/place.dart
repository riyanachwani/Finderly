import 'package:finderly/models/place_category.dart';
import 'package:finderly/utils/geo.dart';
import 'package:finderly/utils/opening_hours.dart';

/// A place found near the user.
class Place {
  const Place({
    required this.id,
    required this.name,
    required this.category,
    required this.location,
    this.address,
    this.phone,
    this.website,
    this.openingHours,
    this.cuisine,
    this.sport,
    this.distanceMeters,
  });

  /// Stable id such as `node/123456`, so favourites survive new searches.
  final String id;
  final String name;
  final PlaceCategory category;
  final GeoPoint location;
  final String? address;
  final String? phone;
  final String? website;
  final String? openingHours;

  /// Cuisine list for food places, e.g. "North Indian, Chinese".
  final String? cuisine;

  /// Sports played at a turf, e.g. "Football, Cricket".
  final String? sport;

  /// Distance from the search centre, filled in after a search.
  final double? distanceMeters;

  /// A one-line description shown under the name in lists.
  String get subtitle {
    final extra = cuisine ?? sport;
    return extra == null ? category.singular : '${category.singular} · $extra';
  }

  /// Whether it is open at [time] (now by default), or null when its
  /// opening hours are missing or can't be read.
  OpenStatus? openStatus([DateTime? time]) =>
      OpeningHours.tryParse(openingHours)?.statusAt(time ?? DateTime.now());

  Place withDistanceFrom(GeoPoint origin) =>
      copyWith(distanceMeters: Geo.distanceMeters(origin, location));

  Place copyWith({double? distanceMeters}) => Place(
        id: id,
        name: name,
        category: category,
        location: location,
        address: address,
        phone: phone,
        website: website,
        openingHours: openingHours,
        cuisine: cuisine,
        sport: sport,
        distanceMeters: distanceMeters ?? this.distanceMeters,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category.name,
        'location': location.toJson(),
        if (address != null) 'address': address,
        if (phone != null) 'phone': phone,
        if (website != null) 'website': website,
        if (openingHours != null) 'openingHours': openingHours,
        if (cuisine != null) 'cuisine': cuisine,
        if (sport != null) 'sport': sport,
      };

  /// Restores a saved place. Returns null when the data is unusable.
  static Place? fromJson(Map<String, dynamic> json) {
    final category = PlaceCategory.byName(json['category'] as String?);
    final id = json['id'];
    final name = json['name'];
    final loc = json['location'];
    if (category == null || id is! String || name is! String || loc is! Map) {
      return null;
    }
    return Place(
      id: id,
      name: name,
      category: category,
      location: GeoPoint.fromJson(Map<String, dynamic>.from(loc)),
      address: json['address'] as String?,
      phone: json['phone'] as String?,
      website: json['website'] as String?,
      openingHours: json['openingHours'] as String?,
      cuisine: json['cuisine'] as String?,
      sport: json['sport'] as String?,
    );
  }

  @override
  bool operator ==(Object other) => other is Place && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
