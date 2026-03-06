import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:finderly/models/place.dart';
import 'package:finderly/state/auth_controller.dart';
import 'package:finderly/state/favorites_controller.dart';
import 'package:flutter/foundation.dart';

/// Keeps saved places in Firestore for signed-in users, so they follow the
/// account to a new phone.
///
/// Data lives in `users/{uid}` under a `favorites` list. When someone signs
/// in, places saved on the device and in the cloud are merged, and every
/// later change on the device is written back.
class FavoritesSync {
  FavoritesSync({
    required this.auth,
    required this.favorites,
    FirebaseFirestore? firestore,
  }) : _db = firestore ?? FirebaseFirestore.instance {
    auth.addListener(_onAuthChanged);
    favorites.addListener(_onFavoritesChanged);
    _onAuthChanged();
  }

  final AuthController auth;
  final FavoritesController favorites;
  final FirebaseFirestore _db;

  String? _uid;
  bool _applyingRemote = false;
  Timer? _debounce;

  Future<void> _onAuthChanged() async {
    final uid = auth.user?.uid;
    if (uid == _uid) return;
    _uid = uid;
    if (uid == null) return;
    try {
      final snap = await _db.collection('users').doc(uid).get();
      final remote = decodeRemote(snap.data()?['favorites']);
      _applyingRemote = true;
      await favorites.replaceAll(merge(local: favorites.places, remote: remote));
      _applyingRemote = false;
      await _write();
    } catch (e) {
      _applyingRemote = false;
      debugPrint('Could not sync saved places: $e');
    }
  }

  void _onFavoritesChanged() {
    if (_applyingRemote || _uid == null) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 800), _write);
  }

  Future<void> _write() async {
    final uid = _uid;
    if (uid == null) return;
    try {
      await _db.collection('users').doc(uid).set({
        'favorites': favorites.places.map((p) => p.toJson()).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Could not save places to the cloud: $e');
    }
  }

  void dispose() {
    _debounce?.cancel();
    auth.removeListener(_onAuthChanged);
    favorites.removeListener(_onFavoritesChanged);
  }

  /// Every place from both lists once, device copies winning, newest first
  /// as the device has them, then cloud-only places.
  static List<Place> merge({
    required List<Place> local,
    required List<Place> remote,
  }) {
    final ids = local.map((p) => p.id).toSet();
    final combined = [
      ...local,
      ...remote.where((p) => !ids.contains(p.id)),
    ];
    // FavoritesController lists newest first, so store oldest first.
    return combined.reversed.toList();
  }

  static List<Place> decodeRemote(Object? raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((m) => Place.fromJson(Map<String, dynamic>.from(m)))
        .whereType<Place>()
        .toList();
  }
}
