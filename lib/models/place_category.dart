import 'package:flutter/material.dart';

/// A kind of place Finderly can look for, with the OpenStreetMap tags that
/// identify it.
///
/// Each category maps to one or more `key=value` tag filters. A place matches
/// a category when it carries any one of those tags.
enum PlaceCategory {
  restaurant(
    label: 'Restaurants',
    singular: 'Restaurant',
    icon: Icons.restaurant_rounded,
    color: Color(0xFFE4572E),
    tags: [OsmTag('amenity', 'restaurant')],
  ),
  cafe(
    label: 'Cafes',
    singular: 'Cafe',
    icon: Icons.local_cafe_rounded,
    color: Color(0xFF8A5A44),
    tags: [OsmTag('amenity', 'cafe')],
  ),
  turf(
    label: 'Turfs',
    singular: 'Turf',
    icon: Icons.sports_soccer_rounded,
    color: Color(0xFF2E9E5B),
    tags: [
      OsmTag('leisure', 'pitch'),
      OsmTag('leisure', 'sports_centre'),
    ],
  ),
  fastFood(
    label: 'Fast food',
    singular: 'Fast food',
    icon: Icons.fastfood_rounded,
    color: Color(0xFFF08A24),
    tags: [OsmTag('amenity', 'fast_food')],
  ),
  bakery(
    label: 'Bakeries',
    singular: 'Bakery',
    icon: Icons.bakery_dining_rounded,
    color: Color(0xFFC77D3A),
    tags: [OsmTag('shop', 'bakery'), OsmTag('shop', 'confectionery')],
  ),
  gym(
    label: 'Gyms',
    singular: 'Gym',
    icon: Icons.fitness_center_rounded,
    color: Color(0xFF3D5AFE),
    tags: [OsmTag('leisure', 'fitness_centre')],
  ),
  park(
    label: 'Parks',
    singular: 'Park',
    icon: Icons.park_rounded,
    color: Color(0xFF4E8F3A),
    tags: [OsmTag('leisure', 'park'), OsmTag('leisure', 'garden')],
  ),
  pharmacy(
    label: 'Pharmacies',
    singular: 'Pharmacy',
    icon: Icons.local_pharmacy_rounded,
    color: Color(0xFFC8344A),
    tags: [OsmTag('amenity', 'pharmacy')],
  ),
  atm(
    label: 'ATMs',
    singular: 'ATM',
    icon: Icons.local_atm_rounded,
    color: Color(0xFF2B7A8C),
    tags: [OsmTag('amenity', 'atm'), OsmTag('amenity', 'bank')],
  );

  const PlaceCategory({
    required this.label,
    required this.singular,
    required this.icon,
    required this.color,
    required this.tags,
  });

  /// Plural name used on chips and headings.
  final String label;

  /// Name for a single place of this kind.
  final String singular;
  final IconData icon;

  /// Colour used for this category's map pins and badges.
  final Color color;
  final List<OsmTag> tags;

  /// The category whose tags match [osmTags], or null if none do.
  static PlaceCategory? fromTags(Map<String, String> osmTags) {
    for (final category in values) {
      for (final tag in category.tags) {
        if (osmTags[tag.key] == tag.value) return category;
      }
    }
    return null;
  }

  /// Looks a category up by its [name], for restoring saved data.
  static PlaceCategory? byName(String? name) {
    for (final category in values) {
      if (category.name == name) return category;
    }
    return null;
  }
}

/// One OpenStreetMap `key=value` tag.
class OsmTag {
  const OsmTag(this.key, this.value);

  final String key;
  final String value;

  @override
  String toString() => '$key=$value';
}
