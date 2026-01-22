import 'package:finderly/models/place_category.dart';
import 'package:finderly/models/place_filter.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

void main() {
  final places = [
    place('1', name: 'Zest Cafe', distance: 900, phone: '1', cuisine: 'Coffee'),
    place('2',
        name: 'Arena 51',
        category: PlaceCategory.turf,
        distance: 300,
        sport: 'Soccer'),
    place('3',
        name: 'Biryani House',
        category: PlaceCategory.restaurant,
        distance: 1800,
        hours: 'Mo-Su 11:00-23:00',
        address: 'Vijay Nagar'),
  ];

  test('sorts nearest first by default', () {
    expect(const PlaceFilter().apply(places).map((p) => p.id), ['2', '1', '3']);
  });

  test('sorts by name', () {
    final r = const PlaceFilter(sort: PlaceSort.name).apply(places);
    expect(r.map((p) => p.name), ['Arena 51', 'Biryani House', 'Zest Cafe']);
  });

  test('matches every word of the search across fields', () {
    expect(const PlaceFilter(query: 'soccer').apply(places).single.id, '2');
    expect(const PlaceFilter(query: 'vijay').apply(places).single.id, '3');
    expect(const PlaceFilter(query: 'zest coffee').apply(places).single.id, '1');
    expect(const PlaceFilter(query: 'zest soccer').apply(places), isEmpty);
    expect(const PlaceFilter(query: 'RESTAURANT').apply(places).single.id, '3');
  });

  test('filters by distance, phone and hours', () {
    expect(const PlaceFilter(maxDistanceMeters: 1000).apply(places),
        hasLength(2));
    expect(const PlaceFilter(onlyWithPhone: true).apply(places).single.id, '1');
    expect(const PlaceFilter(onlyWithHours: true).apply(places).single.id, '3');
  });

  test('shows only places open at the given time', () {
    const f = PlaceFilter(onlyOpenNow: true);
    // Monday noon: Biryani House is open, the others have no hours.
    expect(f.apply(places, now: DateTime(2026, 12, 14, 12)).single.id, '3');
    expect(f.apply(places, now: DateTime(2026, 12, 14, 9)), isEmpty);
    expect(f.activeCount, 1);
  });

  test('counts active filters and resets them but keeps the query', () {
    const f = PlaceFilter(
      query: 'cafe',
      sort: PlaceSort.name,
      maxDistanceMeters: 1000,
      onlyWithPhone: true,
    );
    expect(f.activeCount, 3);
    final reset = f.reset();
    expect(reset.activeCount, 0);
    expect(reset.query, 'cafe');
  });

  test('copyWith can clear the distance limit', () {
    const f = PlaceFilter(maxDistanceMeters: 500);
    expect(f.copyWith(clearMaxDistance: true).maxDistanceMeters, isNull);
    expect(f.copyWith(onlyWithHours: true).maxDistanceMeters, 500);
  });
}
