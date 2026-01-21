import 'dart:async';
import 'dart:convert';

import 'package:finderly/models/place.dart';
import 'package:finderly/models/place_category.dart';
import 'package:finderly/services/overpass_parser.dart';
import 'package:finderly/services/overpass_query.dart';
import 'package:finderly/utils/geo.dart';
import 'package:http/http.dart' as http;

/// Why a search failed, so the UI can show the right message.
enum PlacesErrorKind { offline, timeout, busy, unexpected }

class PlacesException implements Exception {
  const PlacesException(this.kind, [this.detail]);

  final PlacesErrorKind kind;
  final String? detail;

  String get message => switch (kind) {
        PlacesErrorKind.offline =>
          'You seem to be offline. Check your connection and try again.',
        PlacesErrorKind.timeout =>
          'The search took too long. Try a smaller radius.',
        PlacesErrorKind.busy =>
          'The map service is busy right now. Try again in a moment.',
        PlacesErrorKind.unexpected =>
          'Something went wrong while loading places.',
      };

  @override
  String toString() => 'PlacesException($kind${detail == null ? '' : ': $detail'})';
}

/// Loads nearby places from OpenStreetMap's Overpass API.
///
/// Tries each endpoint in turn so one busy server does not break search,
/// and keeps recent results in memory so switching tabs or categories back
/// and forth stays instant.
class PlacesRepository {
  PlacesRepository({
    http.Client? client,
    List<Uri>? endpoints,
    this.cacheTtl = const Duration(minutes: 10),
    this.requestTimeout = const Duration(seconds: 30),
    DateTime Function()? clock,
  })  : _client = client ?? http.Client(),
        _endpoints = endpoints ?? defaultEndpoints,
        _now = clock ?? DateTime.now;

  static final defaultEndpoints = [
    Uri.parse('https://overpass-api.de/api/interpreter'),
    Uri.parse('https://overpass.kumi.systems/api/interpreter'),
  ];

  final http.Client _client;
  final List<Uri> _endpoints;
  final Duration cacheTtl;
  final Duration requestTimeout;
  final DateTime Function() _now;
  final _cache = <String, _CacheEntry>{};

  /// Places within [radiusMeters] of [center], nearest first.
  Future<List<Place>> nearby({
    required GeoPoint center,
    required int radiusMeters,
    required Set<PlaceCategory> categories,
  }) async {
    final key = cacheKey(center, radiusMeters, categories);
    final cached = _cache[key];
    if (cached != null && _now().difference(cached.at) < cacheTtl) {
      return cached.places;
    }

    final query = OverpassQuery.nearby(
      center: center,
      radiusMeters: radiusMeters,
      categories: categories,
    );

    PlacesException? lastError;
    for (final endpoint in _endpoints) {
      try {
        final places = await _fetch(endpoint, query);
        final sorted = places.map((p) => p.withDistanceFrom(center)).toList()
          ..sort((a, b) => a.distanceMeters!.compareTo(b.distanceMeters!));
        _cache[key] = _CacheEntry(sorted, _now());
        return sorted;
      } on PlacesException catch (e) {
        lastError = e;
      }
    }
    throw lastError ?? const PlacesException(PlacesErrorKind.unexpected);
  }

  void clearCache() => _cache.clear();

  /// Searches within about 100 m of each other share a cache entry.
  static String cacheKey(
      GeoPoint center, int radius, Set<PlaceCategory> categories) {
    final names = categories.map((c) => c.name).toList()..sort();
    return '${center.latitude.toStringAsFixed(3)},'
        '${center.longitude.toStringAsFixed(3)}|$radius|${names.join(',')}';
  }

  Future<List<Place>> _fetch(Uri endpoint, String query) async {
    final http.Response response;
    try {
      response = await _client
          .post(endpoint, body: {'data': query})
          .timeout(requestTimeout);
    } on TimeoutException {
      throw const PlacesException(PlacesErrorKind.timeout);
    } on http.ClientException catch (e) {
      throw PlacesException(PlacesErrorKind.offline, e.message);
    } catch (e) {
      throw PlacesException(PlacesErrorKind.offline, '$e');
    }

    if (response.statusCode == 504) {
      throw const PlacesException(PlacesErrorKind.timeout);
    }
    if (response.statusCode == 429 || response.statusCode >= 500) {
      throw PlacesException(PlacesErrorKind.busy, 'HTTP ${response.statusCode}');
    }
    if (response.statusCode != 200) {
      throw PlacesException(
          PlacesErrorKind.unexpected, 'HTTP ${response.statusCode}');
    }
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Not a JSON object');
      }
      return OverpassParser.parse(decoded);
    } on FormatException catch (e) {
      throw PlacesException(PlacesErrorKind.unexpected, e.message);
    }
  }
}

class _CacheEntry {
  _CacheEntry(this.places, this.at);
  final List<Place> places;
  final DateTime at;
}
