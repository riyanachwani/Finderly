import 'package:finderly/utils/geo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Geo.distanceMeters', () {
    test('is zero for the same point', () {
      const p = GeoPoint(22.7196, 75.8577);
      expect(Geo.distanceMeters(p, p), 0);
    });

    test('matches the known Indore to Bhopal distance', () {
      const indore = GeoPoint(22.7196, 75.8577);
      const bhopal = GeoPoint(23.2599, 77.4126);
      final km = Geo.distanceMeters(indore, bhopal) / 1000;
      expect(km, closeTo(170, 3));
    });

    test('is symmetric', () {
      const a = GeoPoint(10, 20);
      const b = GeoPoint(11, 21);
      expect(Geo.distanceMeters(a, b), closeTo(Geo.distanceMeters(b, a), 1e-6));
    });
  });

  group('Geo.formatDistance', () {
    test('rounds short distances to 10 m', () {
      expect(Geo.formatDistance(343), '340 m');
      expect(Geo.formatDistance(5), '10 m');
    });

    test('uses one decimal under 10 km', () {
      expect(Geo.formatDistance(1234), '1.2 km');
    });

    test('uses whole km from 10 km', () {
      expect(Geo.formatDistance(14600), '15 km');
    });

    test('never shows less than 10 m', () {
      expect(Geo.formatDistance(0), '10 m');
      expect(Geo.formatDistance(-20), '10 m');
    });
  });

  group('Geo.walkingTime', () {
    test('is at least one minute', () {
      expect(Geo.walkingTime(10), '1 min walk');
    });

    test('shows minutes under an hour', () {
      expect(Geo.walkingTime(800), '10 min walk');
    });

    test('shows hours and minutes for long walks', () {
      expect(Geo.walkingTime(80 * 70), '1 h 10 min walk');
      expect(Geo.walkingTime(80 * 120), '2 h walk');
    });
  });

  test('GeoPoint validity and JSON', () {
    expect(const GeoPoint(91, 0).isValid, isFalse);
    expect(const GeoPoint(0, 181).isValid, isFalse);
    const p = GeoPoint(22.5, 75.5);
    expect(GeoPoint.fromJson(p.toJson()), p);
  });
}
