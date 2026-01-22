import 'dart:convert';

import 'package:finderly/models/picked_location.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The last few areas the user searched around, newest first, kept on the
/// device so they can jump back in a tap.
class LocationHistory extends ChangeNotifier {
  static const _key = 'locations.recent.v1';
  static const maxItems = 5;

  List<PickedLocation> _recent = const [];
  List<PickedLocation> get recent => List.unmodifiable(_recent);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        _recent = decoded
            .map(PickedLocation.fromJson)
            .whereType<PickedLocation>()
            .take(maxItems)
            .toList();
        notifyListeners();
      }
    } on FormatException {
      await prefs.remove(_key);
    }
  }

  /// Puts [location] at the top, dropping an older pick of the same spot.
  Future<void> add(PickedLocation location) async {
    _recent = [
      location,
      ..._recent.where((l) => !l.sameSpotAs(location)),
    ].take(maxItems).toList();
    notifyListeners();
    await _save();
  }

  Future<void> remove(PickedLocation location) async {
    _recent = _recent.where((l) => !identical(l, location)).toList();
    notifyListeners();
    await _save();
  }

  Future<void> clear() async {
    _recent = const [];
    notifyListeners();
    await _save();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _key, jsonEncode(_recent.map((l) => l.toJson()).toList()));
  }
}
