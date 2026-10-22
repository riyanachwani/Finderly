import 'package:finderly/dashboard/nearby_radar.dart';
import 'package:finderly/utils/geo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const center = GeoPoint(22.75, 75.89);

  test('places land in their real direction', () {
    // About 550 m north, east, south and west.
    final north = radarOffset(center, const GeoPoint(22.755, 75.89), 1000);
    final east = radarOffset(center, const GeoPoint(22.75, 75.8954), 1000);
    final south = radarOffset(center, const GeoPoint(22.745, 75.89), 1000);
    final west = radarOffset(center, const GeoPoint(22.75, 75.8846), 1000);
    expect(north.dy, lessThan(-0.5));
    expect(north.dx.abs(), lessThan(0.01));
    expect(east.dx, greaterThan(0.5));
    expect(south.dy, greaterThan(0.5));
    expect(west.dx, lessThan(-0.5));
  });

  test('distance scales with the radius and stays on the radar', () {
    final p = radarOffset(center, const GeoPoint(22.755, 75.89), 2000);
    expect(p.distance, closeTo(0.28, 0.02));
    final far = radarOffset(center, const GeoPoint(22.80, 75.95), 1000);
    expect(far.distance, closeTo(1, 1e-9));
  });

  test('the centre itself sits in the middle', () {
    expect(radarOffset(center, center, 1000).distance, 0);
  });

  test('radar zooms to just past the farthest place', () {
    expect(radarScaleMeters([120, 430], 1500), 500);
    expect(radarScaleMeters([120, 650], 1500), 750);
    expect(radarScaleMeters([1400], 1500), 1500);
    expect(radarScaleMeters([80], 1500), 250);
    expect(radarScaleMeters(<double>[], 3000), 3000);
    expect(radarScaleMeters([900], 500), 500);
  });
}
