import 'package:finderly/auth/auth_widgets.dart';
import 'package:finderly/services/auth_service.dart';
import 'package:finderly/state/auth_controller.dart';
import 'package:finderly/utils/geo.dart';
import 'package:finderly/utils/links.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

void main() {
  group('AuthValidators', () {
    test('email', () {
      expect(AuthValidators.email(''), isNotNull);
      expect(AuthValidators.email('riya@'), isNotNull);
      expect(AuthValidators.email(' riya@example.com '), isNull);
    });

    test('password', () {
      expect(AuthValidators.password(''), isNotNull);
      expect(AuthValidators.password('12345'), isNotNull);
      expect(AuthValidators.password('123456'), isNull);
    });

    test('name', () {
      expect(AuthValidators.name(' '), isNotNull);
      expect(AuthValidators.name('R'), isNotNull);
      expect(AuthValidators.name('Riya'), isNull);
    });
  });

  test('Firebase error codes become plain messages', () {
    expect(FirebaseAuthService.messageForCode('wrong-password'),
        FirebaseAuthService.messageForCode('invalid-credential'));
    expect(FirebaseAuthService.messageForCode('email-already-in-use'),
        contains('already'));
    expect(FirebaseAuthService.messageForCode('something-new'),
        contains('try again'));
  });

  test('first name falls back from display name to email', () {
    expect(const AppUser(uid: '1', displayName: 'Riya Nachwani').firstName,
        'Riya');
    expect(const AppUser(uid: '1', email: 'explorer@example.com').firstName,
        'explorer');
    expect(const AppUser(uid: '1').firstName, 'there');
  });

  test('without Firebase the app runs in guest mode', () async {
    final auth = AuthController(null);
    expect(auth.available, isFalse);
    expect(auth.signedIn, isFalse);
    auth.continueAsGuest();
    expect(auth.isGuest, isTrue);
    expect(auth.signIn('a@b.co', 'secret1'), throwsA(isA<AuthFailure>()));
  });

  group('Links', () {
    test('directions point at the coordinates', () {
      final uri = Links.directions(const GeoPoint(22.75, 75.89));
      expect(uri.host, 'www.google.com');
      expect(uri.queryParameters['destination'], '22.75,75.89');
      expect(uri.queryParameters['api'], '1');
    });

    test('phone links keep only digits and plus', () {
      expect(Links.phone('+91 731-400 1234').toString(), 'tel:+917314001234');
    });

    test('OpenStreetMap link uses the element id', () {
      expect(Links.openStreetMap(place('node/101')).toString(),
          'https://www.openstreetmap.org/node/101');
      expect(Links.openStreetMap(place('custom')).queryParameters['mlat'],
          isNotNull);
    });

    test('share text has name, address and directions', () {
      final text = Links.shareText(place('a', name: 'Brew Lane', address: 'MG Road'));
      expect(text.split('\n'), hasLength(3));
      expect(text, startsWith('Brew Lane\nMG Road\nhttps://'));
    });
  });
}
