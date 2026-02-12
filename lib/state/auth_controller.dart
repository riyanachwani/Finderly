import 'dart:async';

import 'package:finderly/services/auth_service.dart';
import 'package:flutter/foundation.dart';

/// Holds who is signed in. When Firebase is not set up (for example in a
/// web preview without config), [available] is false and the app runs in
/// guest mode with favourites kept on the device only.
class AuthController extends ChangeNotifier {
  AuthController(this._service) {
    final service = _service;
    if (service != null) {
      _user = service.currentUser;
      _sub = service.authStateChanges().listen((user) {
        _user = user;
        notifyListeners();
      });
    }
  }

  final AuthService? _service;
  StreamSubscription<AppUser?>? _sub;

  AppUser? _user;
  AppUser? get user => _user;
  bool get signedIn => _user != null;

  /// Whether accounts can be used at all on this build.
  bool get available => _service != null;

  bool _guest = false;

  /// The user chose to explore without an account.
  bool get isGuest => _guest && !signedIn;

  bool _busy = false;
  bool get busy => _busy;

  void continueAsGuest() {
    _guest = true;
    notifyListeners();
  }

  Future<void> signIn(String email, String password) =>
      _run((s) => s.signIn(email, password));

  Future<void> signUp(String name, String email, String password) =>
      _run((s) => s.signUp(name, email, password));

  Future<void> sendPasswordReset(String email) =>
      _run((s) => s.sendPasswordReset(email));

  Future<void> signOut() async {
    _guest = false;
    await _service?.signOut();
    _user = null;
    notifyListeners();
  }

  Future<void> _run(Future<Object?> Function(AuthService s) action) async {
    final service = _service;
    if (service == null) {
      throw const AuthFailure(
          'Accounts are not set up on this build. Continue as a guest.');
    }
    _busy = true;
    notifyListeners();
    try {
      await action(service);
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
