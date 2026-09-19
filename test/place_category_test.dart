import 'package:finderly/models/place_category.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('finds the category from OpenStreetMap tags', () {
    expect(PlaceCategory.fromTags({'amenity': 'cafe'}), PlaceCategory.cafe);
    expect(PlaceCategory.fromTags({'leisure': 'pitch'}), PlaceCategory.turf);
    expect(PlaceCategory.fromTags({'leisure': 'sports_centre'}),
        PlaceCategory.turf);
    expect(PlaceCategory.fromTags({'shop': 'bakery'}), PlaceCategory.bakery);
  });

  test('returns null for unrelated tags', () {
    expect(PlaceCategory.fromTags({'amenity': 'parking'}), isNull);
    expect(PlaceCategory.fromTags({}), isNull);
  });

  test('looks categories up by name', () {
    expect(PlaceCategory.byName('turf'), PlaceCategory.turf);
    expect(PlaceCategory.byName('nope'), isNull);
    expect(PlaceCategory.byName(null), isNull);
  });

  test('every category has at least one tag and a label', () {
    for (final c in PlaceCategory.values) {
      expect(c.tags, isNotEmpty, reason: c.name);
      expect(c.label, isNotEmpty);
    }
  });
}
