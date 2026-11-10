// Renders Finderly's main screens with sample data into docs/screenshots.
//
// Run with:  flutter test screenshots --update-goldens
//
// Lives outside test/ because pixel output differs between machines, so it
// is not part of the normal test run. The Map tab needs live tiles and is
// not rendered here.
import 'dart:convert';
import 'dart:io';

import 'package:finderly/dashboard/dashboard.dart';
import 'package:finderly/landing.dart';
import 'package:finderly/location/location_picker.dart';
import 'package:finderly/main.dart';
import 'package:finderly/models/place.dart';
import 'package:finderly/models/place_category.dart';
import 'package:finderly/place/place_details.dart';
import 'package:finderly/services/geocoding_service.dart';
import 'package:finderly/services/location_service.dart';
import 'package:finderly/services/places_repository.dart';
import 'package:finderly/state/auth_controller.dart';
import 'package:finderly/state/favorites_controller.dart';
import 'package:finderly/state/settings_controller.dart';
import 'package:finderly/utils/geo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const center = GeoPoint(22.7533, 75.8937);
final shotTime = DateTime(2026, 12, 14, 19, 30);

class _FixedLocation implements LocationService {
  _FixedLocation([this.error]);
  final LocationException? error;
  @override
  Future<GeoPoint> currentPosition() async =>
      error == null ? center : throw error!;
  @override
  Future<void> openSettings() async {}
}

Map<String, dynamic> _node(int id, double lat, double lon, Map<String, String> tags) =>
    {'type': 'node', 'id': id, 'lat': lat, 'lon': lon, 'tags': tags};

final sample = {
  'elements': [
    _node(1, 22.7541, 75.8946, {
      'amenity': 'cafe',
      'name': 'Brew Lane Coffee',
      'cuisine': 'coffee_shop;breakfast',
      'opening_hours': 'Mo-Su 08:00-23:00',
      'phone': '+91 00000 00000',
      'website': 'https://example.com',
      'addr:housenumber': '12',
      'addr:street': 'Scheme 54',
      'addr:city': 'Indore',
    }),
    _node(2, 22.7560, 75.8905, {
      'leisure': 'pitch',
      'sport': 'soccer;cricket',
      'name': 'Kick Off Turf Arena',
      'opening_hours': 'Mo-Su 06:00-24:00',
    }),
    _node(3, 22.7508, 75.8961, {
      'amenity': 'restaurant',
      'name': 'Saffron Courtyard',
      'cuisine': 'north_indian;mughlai',
    }),
    _node(4, 22.7575, 75.8970, {
      'amenity': 'fast_food',
      'name': 'Sarafa Street Bites',
      'cuisine': 'chaat;street_food',
    }),
    _node(5, 22.7490, 75.8890, {
      'shop': 'bakery',
      'name': 'Golden Crust Bakery',
    }),
    _node(6, 22.7600, 75.8920, {
      'leisure': 'fitness_centre',
      'name': 'Iron Pulse Fitness',
    }),
    _node(7, 22.7470, 75.8985, {
      'amenity': 'cafe',
      'name': 'Chai Theory',
      'cuisine': 'tea',
    }),
  ],
};

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> paths) async {
    final loader = FontLoader(family);
    for (final p in paths) {
      final bytes = File(p).readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  await load('Outfit',
      ['assets/fonts/Outfit-Regular.ttf', 'assets/fonts/Outfit-Bold.ttf']);
  await load('WorkSans', [
    'assets/fonts/WorkSans-Regular.ttf',
    'assets/fonts/WorkSans-Bold.ttf',
    'assets/fonts/WorkSans-Italic.ttf',
  ]);
  final sdk = Platform.environment['FLUTTER_ROOT'] ??
      File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.path;
  final icons = File('$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) await load('MaterialIcons', [icons.path]);
}

void main() {
  setUpAll(_loadFonts);
  setUp(() => debugDisableShadows = false);
  tearDown(() => debugDisableShadows = true);

  Future<Widget> app({
    Widget? home,
    ThemeMode theme = ThemeMode.light,
    LocationService? location,
    List<Place> saved = const [],
  }) async {
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({'settings.themeMode': theme.name});
    final settings = SettingsController();
    final favorites = FavoritesController();
    await settings.load();
    await favorites.load();
    for (final p in saved) {
      await favorites.toggle(p);
    }
    return MyApp(
      settings: settings,
      favorites: favorites,
      auth: AuthController(null)..continueAsGuest(),
      location: location ?? _FixedLocation(),
      repository: PlacesRepository(
        client: MockClient((_) async => http.Response(jsonEncode(sample), 200)),
        endpoints: [Uri.parse('https://example.com/api')],
      ),
      geocoding: GeocodingService(client: MockClient((_) async => http.Response('[]', 200))),
      home: home,
    );
  }

  Future<void> shoot(WidgetTester tester, Widget widget, String name,
      {Future<void> Function()? then}) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      await tester.pumpWidget(widget);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      for (final e in find.byType(Image).evaluate()) {
        final image = (e.widget as Image).image;
        await precacheImage(image, e);
      }
    });
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    if (then != null) {
      await then();
      await tester.pump(const Duration(milliseconds: 600));
    }
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('../docs/screenshots/$name.png'));
  }

  final details = Place(
    id: 'node/1',
    name: 'Brew Lane Coffee',
    category: PlaceCategory.cafe,
    location: const GeoPoint(22.7541, 75.8946),
    address: '12, Scheme 54, Indore',
    phone: '+91 00000 00000',
    website: 'https://example.com',
    openingHours: 'Mo-Su 08:00-23:00',
    cuisine: 'Coffee shop, Breakfast',
    distanceMeters: 124,
  );

  testWidgets('landing', (tester) async {
    await shoot(tester, await app(home: const Landing()), '1_landing');
  });

  testWidgets('explore', (tester) async {
    await shoot(tester, await app(home: Dashboard(now: shotTime)), '2_explore');
  });

  testWidgets('explore dark', (tester) async {
    await shoot(tester, await app(home: Dashboard(now: shotTime), theme: ThemeMode.dark),
        '3_explore_dark');
  });

  testWidgets('details', (tester) async {
    await shoot(
        tester,
        await app(home: PlaceDetails(place: details, showMap: false, now: shotTime), saved: [details]),
        '5_place_details');
  });

  testWidgets('saved', (tester) async {
    final turf = Place(
      id: 'node/2',
      name: 'Kick Off Turf Arena',
      category: PlaceCategory.turf,
      location: const GeoPoint(22.7560, 75.8905),
      sport: 'Soccer, Cricket',
    );
    await shoot(tester,
        await app(home: const Dashboard(initialTab: 2), saved: [turf, details]),
        '6_saved');
  });

  testWidgets('profile', (tester) async {
    await shoot(tester, await app(home: const Dashboard(initialTab: 3), saved: [details]),
        '7_profile');
  });

  testWidgets('location off', (tester) async {
    await shoot(
        tester,
        await app(
          home: const Dashboard(),
          location: _FixedLocation(const LocationException(LocationIssue.denied)),
        ),
        '8_location_off');
  });

  testWidgets('filters', (tester) async {
    await shoot(tester, await app(home: Dashboard(now: shotTime)), '9_filters',
        then: () async {
      await tester.tap(find.byTooltip('Filters'));
      await tester.pump();
    });
  });

  testWidgets('location picker', (tester) async {
    await shoot(
        tester, await app(home: const LocationPicker()), '10_location_picker');
  });

  testWidgets('surprise', (tester) async {
    await shoot(tester, await app(home: Dashboard(now: shotTime)), '11_surprise',
        then: () async {
      await tester.tap(find.byTooltip('Surprise me'));
      await tester.pump();
    });
  });
}
