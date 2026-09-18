import 'package:finderly/models/place.dart';
import 'package:finderly/models/place_category.dart';
import 'package:finderly/utils/geo.dart';

const indore = GeoPoint(22.7533, 75.8937);

Place place(
  String id, {
  String? name,
  PlaceCategory category = PlaceCategory.cafe,
  GeoPoint location = indore,
  double? distance,
  String? phone,
  String? hours,
  String? cuisine,
  String? sport,
  String? address,
}) =>
    Place(
      id: id,
      name: name ?? 'Place $id',
      category: category,
      location: location,
      distanceMeters: distance,
      phone: phone,
      openingHours: hours,
      cuisine: cuisine,
      sport: sport,
      address: address,
    );

/// A small Overpass response with a cafe node, a turf way, an unnamed
/// restaurant (dropped) and an unnamed park (kept with a fallback name).
const overpassSample = {
  'elements': [
    {
      'type': 'node',
      'id': 101,
      'lat': 22.7540,
      'lon': 75.8940,
      'tags': {
        'amenity': 'cafe',
        'name': 'Brew Lane',
        'cuisine': 'coffee_shop;breakfast',
        'opening_hours': 'Mo-Su 08:00-23:00',
        'phone': '+91 731 400 1234',
        'website': 'brewlane.in',
        'addr:housenumber': '12',
        'addr:street': 'MG Road',
        'addr:city': 'Indore',
      },
    },
    {
      'type': 'way',
      'id': 202,
      'center': {'lat': 22.7600, 'lon': 75.9000},
      'tags': {'leisure': 'pitch', 'sport': 'soccer;cricket', 'name': 'Kick Off Arena'},
    },
    {
      'type': 'node',
      'id': 303,
      'lat': 22.75,
      'lon': 75.89,
      'tags': {'amenity': 'restaurant'},
    },
    {
      'type': 'relation',
      'id': 404,
      'center': {'lat': 22.7510, 'lon': 75.8900},
      'tags': {'leisure': 'park'},
    },
  ],
};
