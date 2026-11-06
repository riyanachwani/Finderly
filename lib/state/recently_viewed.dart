import 'dart:convert';

import 'package:finderly/models/place.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Places opened lately, newest first, kept on the device so a spot seen
/// earlier is easy to find again without saving it.
class RecentlyViewed extends ChangeNotifier {
  static const _key = 'places.recent.v1';
  static const maxItems = 12;

  List<Place> _places = const [];
  List<Place> get places => List.unmodifiable(_places);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        _places = decoded
            .whereType<Map>()
            .map((m) => Place.fromJson(Map<String, dynamic>.from(m)))
            .whereType<Place>()
            .take(maxItems)
            .toList();
        notifyListeners();
      }
    } on FormatException {
      await prefs.remove(_key);
    }
  }

  /// Moves [place] to the top, dropping its older entry.
  Future<void> add(Place place) async {
    _places = [
      place,
      ..._places.where((p) => p.id != place.id),
    ].take(maxItems).toList();
    notifyListeners();
    await _save();
  }

  Future<void> clear() async {
    _places = const [];
    notifyListeners();
    await _save();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _key, jsonEncode(_places.map((p) => p.toJson()).toList()));
  }
}
