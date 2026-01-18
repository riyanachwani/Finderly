import 'package:finderly/models/place_category.dart';
import 'package:finderly/utils/geo.dart';

/// Builds Overpass QL queries for places around a point.
///
/// Overpass is OpenStreetMap's free read API, so Finderly needs no paid
/// places key.
class OverpassQuery {
  OverpassQuery._();

  /// Upper bound on results per search, to keep responses quick on mobile.
  static const defaultLimit = 80;

  /// A query for every place in [categories] within [radiusMeters] of
  /// [center]. Ways and relations come back with a centre point.
  static String nearby({
    required GeoPoint center,
    required int radiusMeters,
    required Iterable<PlaceCategory> categories,
    int limit = defaultLimit,
    int timeoutSeconds = 25,
  }) {
    if (radiusMeters <= 0) {
      throw ArgumentError.value(radiusMeters, 'radiusMeters', 'must be > 0');
    }
    final cats = categories.toSet();
    if (cats.isEmpty) {
      throw ArgumentError.value(categories, 'categories', 'must not be empty');
    }
    final around =
        '(around:$radiusMeters,${_coord(center.latitude)},${_coord(center.longitude)})';
    final buffer = StringBuffer('[out:json][timeout:$timeoutSeconds];\n(\n');
    final seen = <String>{};
    for (final category in PlaceCategory.values.where(cats.contains)) {
      for (final tag in category.tags) {
        if (!seen.add(tag.toString())) continue;
        buffer.writeln('  nwr["${tag.key}"="${tag.value}"]$around;');
      }
    }
    buffer.write(');\nout center tags $limit;');
    return buffer.toString();
  }

  static String _coord(double v) => v.toStringAsFixed(6);
}
