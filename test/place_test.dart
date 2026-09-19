import 'package:finderly/models/place.dart';
import 'package:finderly/models/place_category.dart';
import 'package:finderly/utils/geo.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

void main() {
  test('round-trips through JSON', () {
    final original = place('node/1',
        name: 'Brew Lane',
        phone: '123',
        hours: 'Mo-Su 08:00-23:00',
        cuisine: 'Coffee shop',
        address: '12, MG Road');
    final restored = Place.fromJson(original.toJson())!;
    expect(restored.id, original.id);
    expect(restored.name, 'Brew Lane');
    expect(restored.category, PlaceCategory.cafe);
    expect(restored.location, original.location);
    expect(restored.phone, '123');
    expect(restored.openingHours, 'Mo-Su 08:00-23:00');
    expect(restored.cuisine, 'Coffee shop');
    expect(restored.address, '12, MG Road');
  });

  test('rejects JSON with an unknown category or missing fields', () {
    expect(Place.fromJson({'id': 'x', 'name': 'y', 'category': 'zoo'}), isNull);
    expect(Place.fromJson({'name': 'y', 'category': 'cafe'}), isNull);
  });

  test('subtitle adds cuisine or sport when known', () {
    expect(place('a').subtitle, 'Cafe');
    expect(place('b', cuisine: 'Coffee').subtitle, 'Cafe · Coffee');
    expect(
        place('c', category: PlaceCategory.turf, sport: 'Soccer').subtitle,
        'Turf · Soccer');
  });

  test('withDistanceFrom fills in the distance', () {
    final p = place('a', location: const GeoPoint(22.7543, 75.8937));
    final d = p.withDistanceFrom(indore).distanceMeters!;
    expect(d, closeTo(111, 2));
  });

  test('places with the same id are equal', () {
    expect(place('a', name: 'One'), place('a', name: 'Two'));
  });
}
