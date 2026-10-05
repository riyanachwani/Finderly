import 'package:finderly/models/place_category.dart';
import 'package:finderly/services/overpass_parser.dart';
import 'package:finderly/services/overpass_query.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

void main() {
  group('OverpassQuery.nearby', () {
    test('includes every tag of the chosen categories once', () {
      final q = OverpassQuery.nearby(
        center: indore,
        radiusMeters: 1500,
        categories: {PlaceCategory.turf, PlaceCategory.cafe},
      );
      expect(q, startsWith('[out:json][timeout:25];'));
      expect(q, contains('nwr["amenity"="cafe"](around:1500,22.753300,75.893700);'));
      expect(q, contains('nwr["leisure"="pitch"]'));
      expect(q, contains('nwr["leisure"="sports_centre"]'));
      expect(q, isNot(contains('restaurant')));
      expect(q, endsWith('out center tags 80;'));
    });

    test('uses the given limit', () {
      final q = OverpassQuery.nearby(
          center: indore,
          radiusMeters: 500,
          categories: {PlaceCategory.atm},
          limit: 10);
      expect(q, endsWith('out center tags 10;'));
    });

    test('rejects a zero radius or no categories', () {
      expect(
          () => OverpassQuery.nearby(
              center: indore, radiusMeters: 0, categories: {PlaceCategory.cafe}),
          throwsArgumentError);
      expect(
          () => OverpassQuery.nearby(
              center: indore, radiusMeters: 100, categories: const {}),
          throwsArgumentError);
    });
  });

  group('OverpassParser', () {
    final places = OverpassParser.parse(overpassSample);

    test('keeps named places and unnamed parks, drops unnamed food', () {
      expect(places.map((p) => p.id),
          ['node/101', 'way/202', 'relation/404']);
    });

    test('reads the details of a node', () {
      final cafe = places.first;
      expect(cafe.name, 'Brew Lane');
      expect(cafe.category, PlaceCategory.cafe);
      expect(cafe.location.latitude, 22.7540);
      expect(cafe.cuisine, 'Coffee shop, Breakfast');
      expect(cafe.openingHours, 'Mo-Su 08:00-23:00');
      expect(cafe.phone, '+91 731 400 1234');
      expect(cafe.website, 'https://brewlane.in');
      expect(cafe.address, '12, MG Road, Indore');
    });

    test('uses the centre of ways and relations', () {
      final turf = places[1];
      expect(turf.category, PlaceCategory.turf);
      expect(turf.location.longitude, 75.9);
      expect(turf.sport, 'Soccer, Cricket');
    });

    test('gives unnamed parks a readable name', () {
      expect(places.last.name, 'Park');
    });

    test('ignores duplicates and malformed elements', () {
      final parsed = OverpassParser.parse({
        'elements': [
          overpassSample['elements']![0],
          overpassSample['elements']![0],
          'junk',
          {'type': 'node', 'id': 9, 'tags': {'amenity': 'cafe', 'name': 'No position'}},
          {'type': 'node', 'id': 10, 'lat': 95, 'lon': 0, 'tags': {'amenity': 'cafe', 'name': 'Bad lat'}},
        ],
      });
      expect(parsed, hasLength(1));
    });

    test('returns nothing for an unexpected response', () {
      expect(OverpassParser.parse({}), isEmpty);
      expect(OverpassParser.parse({'elements': 'x'}), isEmpty);
    });

    test('formats lists and addresses', () {
      expect(OverpassParser.humanList(' north_indian ; chinese,'),
          'North indian, Chinese');
      expect(OverpassParser.humanList(''), isNull);
      expect(OverpassParser.formatAddress({'addr:full': 'Near the fort'}),
          'Near the fort');
      expect(OverpassParser.formatAddress({}), isNull);
    });
  });
}
