import 'package:finderly/models/place.dart';
import 'package:finderly/models/place_category.dart';
import 'package:finderly/utils/geo.dart';

/// Turns an Overpass JSON response into [Place]s.
class OverpassParser {
  OverpassParser._();

  /// Categories whose places are often unnamed on the map but still useful,
  /// so they get a generic name instead of being dropped.
  static const _unnamedAllowed = {
    PlaceCategory.turf,
    PlaceCategory.park,
    PlaceCategory.atm,
  };

  static List<Place> parse(Map<String, dynamic> json) {
    final elements = json['elements'];
    if (elements is! List) return const [];
    final places = <Place>[];
    final ids = <String>{};
    for (final raw in elements) {
      if (raw is! Map) continue;
      final place = parseElement(Map<String, dynamic>.from(raw));
      if (place != null && ids.add(place.id)) places.add(place);
    }
    return places;
  }

  static Place? parseElement(Map<String, dynamic> e) {
    final type = e['type'];
    final id = e['id'];
    if (type is! String || id == null) return null;

    final rawTags = e['tags'];
    if (rawTags is! Map) return null;
    final tags = rawTags.map((k, v) => MapEntry('$k', '$v'));

    final category = PlaceCategory.fromTags(tags);
    if (category == null) return null;

    final point = _location(e);
    if (point == null || !point.isValid) return null;

    var name = tags['name:en'] ?? tags['name'];
    if (name == null || name.trim().isEmpty) {
      if (!_unnamedAllowed.contains(category)) return null;
      name = category.singular;
    }

    return Place(
      id: '$type/$id',
      name: name.trim(),
      category: category,
      location: point,
      address: formatAddress(tags),
      phone: _firstOf(tags, const ['phone', 'contact:phone', 'contact:mobile']),
      website: _normaliseUrl(
          _firstOf(tags, const ['website', 'contact:website', 'url'])),
      openingHours: tags['opening_hours'],
      cuisine: humanList(tags['cuisine']),
      sport: humanList(tags['sport']),
    );
  }

  /// "12, MG Road, Indore" from the `addr:*` tags, or null.
  static String? formatAddress(Map<String, String> tags) {
    final street = [tags['addr:housenumber'], tags['addr:street']]
        .whereType<String>()
        .where((s) => s.trim().isNotEmpty)
        .join(', ');
    final parts = <String>[
      if (street.isNotEmpty) street,
      if (tags['addr:suburb'] case final s? when s.isNotEmpty) s,
      if (tags['addr:city'] case final c? when c.isNotEmpty) c,
    ];
    if (parts.isEmpty) return tags['addr:full'];
    return parts.join(', ');
  }

  /// "north_indian;chinese" becomes "North indian, Chinese".
  static String? humanList(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final items = value
        .split(RegExp(r'[;,]'))
        .map((s) => s.trim().replaceAll('_', ' '))
        .where((s) => s.isNotEmpty)
        .map((s) => s[0].toUpperCase() + s.substring(1))
        .toList();
    return items.isEmpty ? null : items.join(', ');
  }

  static GeoPoint? _location(Map<String, dynamic> e) {
    final lat = e['lat'];
    final lon = e['lon'];
    if (lat is num && lon is num) return GeoPoint(lat.toDouble(), lon.toDouble());
    final center = e['center'];
    if (center is Map && center['lat'] is num && center['lon'] is num) {
      return GeoPoint(
        (center['lat'] as num).toDouble(),
        (center['lon'] as num).toDouble(),
      );
    }
    return null;
  }

  static String? _firstOf(Map<String, String> tags, List<String> keys) {
    for (final k in keys) {
      final v = tags[k];
      if (v != null && v.trim().isNotEmpty) return v.split(';').first.trim();
    }
    return null;
  }

  static String? _normaliseUrl(String? url) {
    if (url == null) return null;
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    return 'https://$url';
  }
}
