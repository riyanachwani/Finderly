import 'dart:convert';

import 'package:finderly/services/geocoding_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const sample = [
    {
      'lat': '22.7533',
      'lon': '75.8937',
      'display_name': 'Vijay Nagar, Indore, Madhya Pradesh, India',
    },
    {'lat': 'x', 'lon': '1', 'display_name': 'Broken'},
  ];

  test('parses suggestions and skips broken entries', () {
    final r = GeocodingService.parse(sample);
    expect(r, hasLength(1));
    expect(r.single.shortLabel, 'Vijay Nagar');
    expect(r.single.point.latitude, 22.7533);
    expect(GeocodingService.parse({'not': 'a list'}), isEmpty);
  });

  test('skips the network for very short queries', () async {
    var called = false;
    final service = GeocodingService(
      client: MockClient((_) async {
        called = true;
        return http.Response('[]', 200);
      }),
    );
    expect(await service.search(' a '), isEmpty);
    expect(called, isFalse);
  });

  test('sends the query and an identifying user agent', () async {
    late http.Request sent;
    final service = GeocodingService(
      client: MockClient((req) async {
        sent = req;
        return http.Response(jsonEncode(sample), 200);
      }),
    );
    final r = await service.search('Vijay Nagar');
    expect(r, hasLength(1));
    expect(sent.url.queryParameters['q'], 'Vijay Nagar');
    expect(sent.url.queryParameters['format'], 'jsonv2');
    expect(sent.headers['User-Agent'], startsWith('Finderly'));
  });

  test('throws on a failed request', () {
    final service =
        GeocodingService(client: MockClient((_) async => http.Response('', 500)));
    expect(service.search('Indore'), throwsA(isA<http.ClientException>()));
  });
}
