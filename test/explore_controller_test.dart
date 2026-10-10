import 'dart:convert';

import 'package:finderly/models/place_category.dart';
import 'package:finderly/models/place_filter.dart';
import 'package:finderly/services/location_service.dart';
import 'package:finderly/services/places_repository.dart';
import 'package:finderly/state/explore_controller.dart';
import 'package:finderly/utils/geo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fixtures.dart';

class FakeLocation implements LocationService {
  FakeLocation({this.point = indore, this.error});
  final GeoPoint point;
  LocationException? error;

  @override
  Future<GeoPoint> currentPosition() async {
    if (error != null) throw error!;
    return point;
  }

  @override
  Future<void> openSettings() async {}
}

void main() {
  late List<String> queries;
  late int statusCode;

  ExploreController build({LocationService? location}) {
    queries = [];
    statusCode = 200;
    final repo = PlacesRepository(
      client: MockClient((req) async {
        queries.add(Uri.splitQueryString(req.body)['data']!);
        return http.Response(jsonEncode(overpassSample), statusCode);
      }),
      endpoints: [Uri.parse('https://a.example/api')],
    );
    return ExploreController(
        repository: repo, location: location ?? FakeLocation());
  }

  test('searches around the device location', () async {
    final c = build();
    expect(c.status, ExploreStatus.idle);
    await c.useMyLocation();
    expect(c.status, ExploreStatus.ready);
    expect(c.center, indore);
    expect(c.usingDeviceLocation, isTrue);
    expect(c.results, hasLength(3));
    expect(queries.single, contains('around:1500'));
  });

  test('reports location problems without searching', () async {
    final c = build(
        location: FakeLocation(
            error: const LocationException(LocationIssue.deniedForever)));
    await c.useMyLocation();
    expect(c.status, ExploreStatus.error);
    expect(c.locationError?.issue, LocationIssue.deniedForever);
    expect(c.errorMessage, contains('Settings'));
    expect(queries, isEmpty);
  });

  test('searches around an area picked by name', () async {
    final c = build();
    await c.useManualLocation(const GeoPoint(22.72, 75.86), 'Rajwada');
    expect(c.centerLabel, 'Rajwada');
    expect(c.usingDeviceLocation, isFalse);
    expect(queries.single, contains('22.720000,75.860000'));
  });

  test('narrows the search to one category and back to all', () async {
    final c = build();
    await c.useMyLocation();
    await c.selectCategory(PlaceCategory.turf);
    expect(c.selectedCategories, {PlaceCategory.turf});
    expect(queries.last, contains('leisure'));
    expect(queries.last, isNot(contains('amenity')));
    await c.selectCategory(null);
    expect(c.showingAll, isTrue);
  });

  test('changing the radius searches again', () async {
    final c = build();
    await c.useMyLocation();
    await c.setRadius(5000);
    expect(c.radiusMeters, 5000);
    expect(queries.last, contains('around:5000'));
    await c.setRadius(5000);
    expect(queries, hasLength(2));
  });

  test('text search and filters work on loaded results', () async {
    final c = build();
    await c.useMyLocation();
    c.setQuery('brew');
    expect(c.results.single.name, 'Brew Lane');
    c.setFilter(const PlaceFilter(onlyWithPhone: true));
    expect(c.results.single.name, 'Brew Lane');
    expect(queries, hasLength(1));
  });

  test('shows a network error and recovers on refresh', () async {
    final c = build();
    statusCode = 503;
    await c.useMyLocation();
    expect(c.status, ExploreStatus.error);
    expect(c.placesError?.kind, PlacesErrorKind.busy);
    statusCode = 200;
    await c.refresh();
    expect(c.status, ExploreStatus.ready);
  });
}
