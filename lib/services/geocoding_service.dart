import 'dart:convert';

import 'package:finderly/utils/geo.dart';
import 'package:http/http.dart' as http;

/// A named area the user can search from instead of their GPS position.
class LocationSuggestion {
  const LocationSuggestion({required this.label, required this.point});

  final String label;
  final GeoPoint point;

  /// The first part of the label, e.g. "Vijay Nagar" from
  /// "Vijay Nagar, Indore, Madhya Pradesh, India".
  String get shortLabel => label.split(',').first.trim();
}

/// Looks up areas by name with OpenStreetMap's Nominatim service, which needs
/// no key. Used when location is off or the user wants to look elsewhere.
class GeocodingService {
  GeocodingService({http.Client? client, Uri? endpoint})
      : _client = client ?? http.Client(),
        _endpoint =
            endpoint ?? Uri.parse('https://nominatim.openstreetmap.org/search');

  final http.Client _client;
  final Uri _endpoint;

  Future<List<LocationSuggestion>> search(String query, {int limit = 6}) async {
    final q = query.trim();
    if (q.length < 2) return const [];
    final uri = _endpoint.replace(queryParameters: {
      'q': q,
      'format': 'jsonv2',
      'limit': '$limit',
      'addressdetails': '0',
    });
    final response = await _client.get(uri, headers: const {
      'User-Agent': 'Finderly/1.0 (Flutter app)',
      'Accept-Language': 'en',
    }).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw http.ClientException('HTTP ${response.statusCode}', uri);
    }
    return parse(jsonDecode(utf8.decode(response.bodyBytes)));
  }

  /// Names the area around [point], e.g. "Vijay Nagar" with "Indore,
  /// Madhya Pradesh", for a spot picked on the map. Returns null when the
  /// service has no name for it.
  Future<LocationSuggestion?> reverse(GeoPoint point) async {
    final uri = _endpoint.replace(
      path: _endpoint.path.replaceFirst(RegExp(r'search$'), 'reverse'),
      queryParameters: {
        'lat': '${point.latitude}',
        'lon': '${point.longitude}',
        'format': 'jsonv2',
        'zoom': '16',
        'addressdetails': '1',
      },
    );
    final response = await _client.get(uri, headers: const {
      'User-Agent': 'Finderly/1.0 (Flutter app)',
      'Accept-Language': 'en',
    }).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw http.ClientException('HTTP ${response.statusCode}', uri);
    }
    return parseReverse(jsonDecode(utf8.decode(response.bodyBytes)), point);
  }

  /// Builds a short label from a reverse lookup's address parts, preferring
  /// the neighbourhood, then the city and state for context.
  static LocationSuggestion? parseReverse(Object? decoded, GeoPoint point) {
    if (decoded is! Map) return null;
    final address = decoded['address'];
    String? pick(List<String> keys) {
      if (address is! Map) return null;
      for (final k in keys) {
        final v = address[k];
        if (v is String && v.trim().isNotEmpty) return v.trim();
      }
      return null;
    }

    final area = pick(['neighbourhood', 'suburb', 'quarter', 'road',
        'village', 'town', 'city_district']);
    final city = pick(['city', 'town', 'village', 'county', 'state_district']);
    final state = pick(['state']);
    final name = area ?? city ?? (decoded['name'] as String?);
    if (name == null || name.isEmpty) {
      final display = decoded['display_name'];
      if (display is! String || display.isEmpty) return null;
      return LocationSuggestion(label: display, point: point);
    }
    final context = [city, state].whereType<String>().where((p) => p != name);
    return LocationSuggestion(
        label: [name, ...context].join(', '), point: point);
  }

  static List<LocationSuggestion> parse(Object? decoded) {
    if (decoded is! List) return const [];
    final results = <LocationSuggestion>[];
    for (final item in decoded) {
      if (item is! Map) continue;
      final lat = double.tryParse('${item['lat']}');
      final lon = double.tryParse('${item['lon']}');
      final name = item['display_name'];
      if (lat == null || lon == null || name is! String) continue;
      results.add(LocationSuggestion(label: name, point: GeoPoint(lat, lon)));
    }
    return results;
  }
}
