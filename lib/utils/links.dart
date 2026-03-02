import 'package:finderly/models/place.dart';
import 'package:finderly/utils/geo.dart';

/// Builds the links that hand off to other apps.
class Links {
  Links._();

  /// Turn-by-turn directions in Google Maps (app if installed, else web).
  static Uri directions(GeoPoint destination, {String mode = 'driving'}) =>
      Uri.https('www.google.com', '/maps/dir/', {
        'api': '1',
        'destination': '${destination.latitude},${destination.longitude}',
        'travelmode': mode,
      });

  /// The place on OpenStreetMap, for checking or improving its details.
  static Uri openStreetMap(Place place) {
    final parts = place.id.split('/');
    if (parts.length == 2) {
      return Uri.https('www.openstreetmap.org', '/${parts[0]}/${parts[1]}');
    }
    return Uri.https('www.openstreetmap.org', '/', {
      'mlat': '${place.location.latitude}',
      'mlon': '${place.location.longitude}',
    });
  }

  /// A `tel:` link with spaces and dashes removed.
  static Uri phone(String number) =>
      Uri(scheme: 'tel', path: number.replaceAll(RegExp(r'[^0-9+]'), ''));

  /// Text for sharing a place with someone.
  static String shareText(Place place) {
    final lines = [
      place.name,
      if (place.address != null) place.address!,
      directions(place.location).toString(),
    ];
    return lines.join('\n');
  }
}
