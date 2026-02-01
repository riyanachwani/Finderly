import 'dart:convert';

import 'package:finderly/models/place.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keeps the user's saved places on the device.
class FavoritesController extends ChangeNotifier {
  FavoritesController();

  static const _prefsKey = 'favorites.v1';

  final Map<String, Place> _byId = {};
  bool _loaded = false;

  bool get isLoaded => _loaded;

  /// Saved places, most recently saved first.
  List<Place> get places => _byId.values.toList().reversed.toList();

  int get count => _byId.length;

  bool contains(Place place) => _byId.containsKey(place.id);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _byId
      ..clear()
      ..addEntries(decode(prefs.getString(_prefsKey)).map((p) => MapEntry(p.id, p)));
    _loaded = true;
    notifyListeners();
  }

  /// Adds the place if it is not saved, otherwise removes it.
  /// Returns true when the place is now saved.
  Future<bool> toggle(Place place) async {
    final saved = !_byId.containsKey(place.id);
    if (saved) {
      _byId[place.id] = place;
    } else {
      _byId.remove(place.id);
    }
    notifyListeners();
    await _persist();
    return saved;
  }

  Future<void> remove(Place place) async {
    if (_byId.remove(place.id) == null) return;
    notifyListeners();
    await _persist();
  }

  /// Replaces the saved list, e.g. with places restored from the cloud.
  Future<void> replaceAll(Iterable<Place> places) async {
    _byId
      ..clear()
      ..addEntries(places.map((p) => MapEntry(p.id, p)));
    notifyListeners();
    await _persist();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, encode(_byId.values));
  }

  static String encode(Iterable<Place> places) =>
      jsonEncode(places.map((p) => p.toJson()).toList());

  /// Reads saved places, skipping any entry that can no longer be read.
  static List<Place> decode(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw);
      if (list is! List) return const [];
      return list
          .whereType<Map>()
          .map((m) => Place.fromJson(Map<String, dynamic>.from(m)))
          .whereType<Place>()
          .toList();
    } on FormatException {
      return const [];
    }
  }
}
