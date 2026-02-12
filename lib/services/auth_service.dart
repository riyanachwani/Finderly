import 'package:firebase_auth/firebase_auth.dart';

/// The signed-in person, independent of Firebase types.
class AppUser {
  const AppUser({required this.uid, this.email, this.displayName});

  final String uid;
  final String? email;
  final String? displayName;

  /// What to call the person in greetings.
  String get firstName {
    final name = displayName?.trim();
    if (name != null && name.isNotEmpty) return name.split(' ').first;
    final mail = email;
    if (mail != null && mail.contains('@')) return mail.split('@').first;
    return 'there';
  }
}

class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

abstract class AuthService {
  AppUser? get currentUser;
  Stream<AppUser?> authStateChanges();
  Future<AppUser> signIn(String email, String password);
  Future<AppUser> signUp(String name, String email, String password);
  Future<void> sendPasswordReset(String email);
  Future<void> signOut();
}

class FirebaseAuthService implements AuthService {
  FirebaseAuthService([FirebaseAuth? auth]) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  @override
  AppUser? get currentUser => _map(_auth.currentUser);

  @override
  Stream<AppUser?> authStateChanges() => _auth.authStateChanges().map(_map);

  @override
  Future<AppUser> signIn(String email, String password) => _guard(() async {
        final cred = await _auth.signInWithEmailAndPassword(
            email: email.trim(), password: password);
        return _map(cred.user)!;
      });

  @override
  Future<AppUser> signUp(String name, String email, String password) =>
      _guard(() async {
        final cred = await _auth.createUserWithEmailAndPassword(
            email: email.trim(), password: password);
        await cred.user?.updateDisplayName(name.trim());
        await cred.user?.reload();
        return _map(_auth.currentUser ?? cred.user)!;
      });

  @override
  Future<void> sendPasswordReset(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  @override
  Future<void> signOut() => _auth.signOut();

  static AppUser? _map(User? user) => user == null
      ? null
      : AppUser(uid: user.uid, email: user.email, displayName: user.displayName);

  static Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(messageForCode(e.code));
    }
  }

  /// Plain-language messages for Firebase Auth error codes.
  static String messageForCode(String code) => switch (code) {
        'invalid-email' => 'That email address does not look right.',
        'user-disabled' => 'This account has been turned off.',
        'user-not-found' ||
        'wrong-password' ||
        'invalid-credential' =>
          'The email or password is not correct.',
        'email-already-in-use' =>
          'An account already uses this email. Try logging in.',
        'weak-password' => 'Choose a password with at least 6 characters.',
        'too-many-requests' =>
          'Too many attempts. Wait a moment and try again.',
        'network-request-failed' =>
          'No connection. Check your internet and try again.',
        _ => 'Something went wrong. Please try again.',
      };
}
