import 'dart:convert';

import 'package:finderly/models/place_category.dart';
import 'package:finderly/services/places_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fixtures.dart';

void main() {
  final a = Uri.parse('https://a.example/api');
  final b = Uri.parse('https://b.example/api');

  http.Response ok() => http.Response(jsonEncode(overpassSample), 200);

  Future<List<dynamic>> search(PlacesRepository repo) => repo.nearby(
        center: indore,
        radiusMeters: 1500,
        categories: PlaceCategory.values.toSet(),
      );

  test('returns places nearest first with distances', () async {
    final repo = PlacesRepository(
      client: MockClient((_) async => ok()),
      endpoints: [a],
    );
    final places = await repo.nearby(
      center: indore,
      radiusMeters: 1500,
      categories: {PlaceCategory.cafe},
    );
    final distances = places.map((p) => p.distanceMeters!).toList();
    expect(distances, orderedEquals([...distances]..sort()));
    expect(places, isNotEmpty);
  });

  test('sends the query as form data', () async {
    String? body;
    final repo = PlacesRepository(
      client: MockClient((req) async {
        body = req.body;
        return ok();
      }),
      endpoints: [a],
    );
    await search(repo);
    expect(Uri.splitQueryString(body!)['data'], contains('out center tags'));
  });

  test('falls back to the next server when one is busy', () async {
    final hits = <Uri>[];
    final repo = PlacesRepository(
      client: MockClient((req) async {
        hits.add(req.url);
        return req.url == a ? http.Response('busy', 429) : ok();
      }),
      endpoints: [a, b],
    );
    expect(await search(repo), hasLength(3));
    expect(hits, [a, b]);
  });

  test('caches results until they expire', () async {
    var calls = 0;
    var now = DateTime(2026, 1, 1);
    final repo = PlacesRepository(
      client: MockClient((_) async {
        calls++;
        return ok();
      }),
      endpoints: [a],
      clock: () => now,
    );
    await search(repo);
    await search(repo);
    expect(calls, 1);
    now = now.add(const Duration(minutes: 11));
    await search(repo);
    expect(calls, 2);
    repo.clearCache();
    await search(repo);
    expect(calls, 3);
  });

  test('reports busy, timeout, offline and bad data', () async {
    Future<PlacesErrorKind> kindFor(MockClientHandler handler) async {
      final repo =
          PlacesRepository(client: MockClient(handler), endpoints: [a]);
      try {
        await search(repo);
        fail('expected an error');
      } on PlacesException catch (e) {
        return e.kind;
      }
    }

    expect(await kindFor((_) async => http.Response('', 503)),
        PlacesErrorKind.busy);
    expect(await kindFor((_) async => http.Response('', 504)),
        PlacesErrorKind.timeout);
    expect(await kindFor((_) async => throw http.ClientException('down')),
        PlacesErrorKind.offline);
    expect(await kindFor((_) async => http.Response('<html>', 200)),
        PlacesErrorKind.unexpected);
    expect(await kindFor((_) async => http.Response('', 400)),
        PlacesErrorKind.unexpected);
  });

  test('nearby searches share a cache key', () {
    final cats = {PlaceCategory.cafe, PlaceCategory.turf};
    expect(PlacesRepository.cacheKey(indore, 1000, cats),
        PlacesRepository.cacheKey(indore, 1000, {PlaceCategory.turf, PlaceCategory.cafe}));
    expect(PlacesRepository.cacheKey(indore, 1000, cats),
        isNot(PlacesRepository.cacheKey(indore, 3000, cats)));
  });

  test('every error has a message for people', () {
    for (final kind in PlacesErrorKind.values) {
      expect(PlacesException(kind).message, isNotEmpty);
    }
  });
}
