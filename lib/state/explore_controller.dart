import 'package:finderly/models/place.dart';
import 'package:finderly/models/place_category.dart';
import 'package:finderly/models/place_filter.dart';
import 'package:finderly/services/location_service.dart';
import 'package:finderly/services/places_repository.dart';
import 'package:finderly/utils/geo.dart';
import 'package:flutter/foundation.dart';

enum ExploreStatus { idle, locating, loading, ready, error }

/// Drives the Explore and Map tabs: where to search, what to search for,
/// and the results.
class ExploreController extends ChangeNotifier {
  ExploreController({
    required PlacesRepository repository,
    required LocationService location,
    int radiusMeters = 1500,
  })  : _repository = repository,
        _location = location,
        _radius = radiusMeters;

  static const radiusOptions = [500, 1000, 1500, 3000, 5000];

  final PlacesRepository _repository;
  final LocationService _location;

  ExploreStatus _status = ExploreStatus.idle;
  ExploreStatus get status => _status;

  GeoPoint? _center;
  GeoPoint? get center => _center;

  String _centerLabel = 'Your location';
  String get centerLabel => _centerLabel;

  String? _centerDetail;

  /// Wider context for a picked area, e.g. "Indore, Madhya Pradesh".
  String? get centerDetail => _centerDetail;

  bool _usingDeviceLocation = true;
  bool get usingDeviceLocation => _usingDeviceLocation;

  int _radius;
  int get radiusMeters => _radius;

  /// Empty means every category.
  Set<PlaceCategory> _selected = {};
  Set<PlaceCategory> get selectedCategories => Set.unmodifiable(_selected);
  bool get showingAll => _selected.isEmpty;

  PlaceFilter _filter = const PlaceFilter();
  PlaceFilter get filter => _filter;

  List<Place> _all = const [];

  /// Every place from the last search, before filters.
  List<Place> get allResults => _all;

  /// Places after search text, filters and sort.
  List<Place> get results => _filter.apply(_all);

  LocationException? _locationError;
  LocationException? get locationError => _locationError;

  PlacesException? _placesError;
  PlacesException? get placesError => _placesError;

  String get errorMessage =>
      _locationError?.message ??
      _placesError?.message ??
      'Something went wrong.';

  int _requestId = 0;

  /// Finds the device position, then searches around it.
  Future<void> useMyLocation() async {
    final id = ++_requestId;
    _status = ExploreStatus.locating;
    _locationError = null;
    _placesError = null;
    notifyListeners();
    try {
      final point = await _location.currentPosition();
      if (id != _requestId) return;
      _center = point;
      _centerLabel = 'Your location';
      _centerDetail = null;
      _usingDeviceLocation = true;
    } on LocationException catch (e) {
      if (id != _requestId) return;
      _locationError = e;
      _status = ExploreStatus.error;
      notifyListeners();
      return;
    }
    await _search(id);
  }

  /// Searches around a point the user picked by name.
  Future<void> useManualLocation(GeoPoint point, String label,
      {String? detail}) async {
    final id = ++_requestId;
    _center = point;
    _centerLabel = label;
    _centerDetail = detail;
    _usingDeviceLocation = false;
    _locationError = null;
    await _search(id);
  }

  Future<void> refresh() async {
    if (_center == null) return useMyLocation();
    _repository.clearCache();
    await _search(++_requestId);
  }

  /// Shows one category, or every category when [category] is null.
  Future<void> selectCategory(PlaceCategory? category) async {
    final next = category == null ? <PlaceCategory>{} : {category};
    if (setEquals(next, _selected)) return;
    _selected = next;
    if (_center == null) {
      notifyListeners();
      return;
    }
    await _search(++_requestId);
  }

  Future<void> setRadius(int meters) async {
    if (meters == _radius) return;
    _radius = meters;
    if (_center == null) {
      notifyListeners();
      return;
    }
    await _search(++_requestId);
  }

  void setQuery(String query) {
    if (query == _filter.query) return;
    _filter = _filter.copyWith(query: query);
    notifyListeners();
  }

  void setFilter(PlaceFilter filter) {
    _filter = filter;
    notifyListeners();
  }

  Future<void> _search(int id) async {
    final center = _center;
    if (center == null) return;
    _status = ExploreStatus.loading;
    _placesError = null;
    notifyListeners();
    try {
      final places = await _repository.nearby(
        center: center,
        radiusMeters: _radius,
        categories: _selected.isEmpty ? PlaceCategory.values.toSet() : _selected,
      );
      if (id != _requestId) return;
      _all = places;
      _status = ExploreStatus.ready;
    } on PlacesException catch (e) {
      if (id != _requestId) return;
      _placesError = e;
      _status = ExploreStatus.error;
    }
    notifyListeners();
  }
}
