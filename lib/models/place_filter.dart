import 'package:finderly/models/place.dart';

enum PlaceSort {
  distance('Nearest first'),
  name('Name A to Z');

  const PlaceSort(this.label);
  final String label;
}

/// Narrows and orders a list of places on the device, without a new search.
class PlaceFilter {
  const PlaceFilter({
    this.query = '',
    this.sort = PlaceSort.distance,
    this.maxDistanceMeters,
    this.onlyWithPhone = false,
    this.onlyWithHours = false,
    this.onlyOpenNow = false,
  });

  /// Text matched against the name, cuisine, sport and address.
  final String query;
  final PlaceSort sort;

  /// Hide places further than this; null shows the whole search radius.
  final double? maxDistanceMeters;
  final bool onlyWithPhone;
  final bool onlyWithHours;

  /// Hide places that are closed now or whose hours aren't known.
  final bool onlyOpenNow;

  /// How many filters other than the text search are switched on.
  int get activeCount =>
      (maxDistanceMeters != null ? 1 : 0) +
      (onlyWithPhone ? 1 : 0) +
      (onlyWithHours ? 1 : 0) +
      (onlyOpenNow ? 1 : 0) +
      (sort != PlaceSort.distance ? 1 : 0);

  PlaceFilter copyWith({
    String? query,
    PlaceSort? sort,
    double? maxDistanceMeters,
    bool clearMaxDistance = false,
    bool? onlyWithPhone,
    bool? onlyWithHours,
    bool? onlyOpenNow,
  }) =>
      PlaceFilter(
        query: query ?? this.query,
        sort: sort ?? this.sort,
        maxDistanceMeters:
            clearMaxDistance ? null : maxDistanceMeters ?? this.maxDistanceMeters,
        onlyWithPhone: onlyWithPhone ?? this.onlyWithPhone,
        onlyWithHours: onlyWithHours ?? this.onlyWithHours,
        onlyOpenNow: onlyOpenNow ?? this.onlyOpenNow,
      );

  /// Clears every filter but keeps the text search, for "Clear filters".
  PlaceFilter reset() => PlaceFilter(query: query);

  /// Filters and sorts [places]. [now] is the time "open now" is checked
  /// against, for tests.
  List<Place> apply(Iterable<Place> places, {DateTime? now}) {
    final time = now ?? DateTime.now();
    final terms = query
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList();
    final result = places.where((p) {
      if (onlyWithPhone && p.phone == null) return false;
      if (onlyWithHours && p.openingHours == null) return false;
      if (onlyOpenNow && p.openStatus(time)?.isOpen != true) return false;
      final max = maxDistanceMeters;
      if (max != null && (p.distanceMeters ?? double.infinity) > max) {
        return false;
      }
      if (terms.isEmpty) return true;
      final haystack = [
        p.name,
        p.category.label,
        p.category.singular,
        p.cuisine,
        p.sport,
        p.address,
      ].whereType<String>().join(' ').toLowerCase();
      return terms.every(haystack.contains);
    }).toList();

    switch (sort) {
      case PlaceSort.distance:
        result.sort((a, b) => (a.distanceMeters ?? double.infinity)
            .compareTo(b.distanceMeters ?? double.infinity));
      case PlaceSort.name:
        result.sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    }
    return result;
  }
}
