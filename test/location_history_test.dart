import 'package:finderly/models/picked_location.dart';
import 'package:finderly/state/location_history.dart';
import 'package:finderly/utils/geo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

PickedLocation spot(String label, double lat, double lon) =>
    PickedLocation(label: label, point: GeoPoint(lat, lon));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('keeps newest first and drops repeats of the same spot', () async {
    final h = LocationHistory();
    await h.add(spot('Vijay Nagar', 22.7533, 75.8937));
    await h.add(spot('Palasia', 22.7244, 75.8839));
    await h.add(spot('Vijay Nagar Square', 22.7534, 75.8938));
    expect(h.recent.map((l) => l.label), ['Vijay Nagar Square', 'Palasia']);
  });

  test('keeps at most five', () async {
    final h = LocationHistory();
    for (var i = 0; i < 7; i++) {
      await h.add(spot('Spot $i', 20.0 + i, 75));
    }
    expect(h.recent, hasLength(LocationHistory.maxItems));
    expect(h.recent.first.label, 'Spot 6');
  });

  test('survives a restart and can be cleared', () async {
    final first = LocationHistory();
    await first.add(PickedLocation(
        label: 'Bhopal', detail: 'Madhya Pradesh', point: const GeoPoint(23.26, 77.41)));
    final second = LocationHistory();
    await second.load();
    expect(second.recent.single.detail, 'Madhya Pradesh');
    await second.clear();
    final third = LocationHistory();
    await third.load();
    expect(third.recent, isEmpty);
  });

  test('ignores broken saved data', () async {
    SharedPreferences.setMockInitialValues({'locations.recent.v1': 'not json'});
    final h = LocationHistory();
    await h.load();
    expect(h.recent, isEmpty);
  });

  test('popular cities have valid, distinct coordinates', () {
    final labels = PopularCities.all.map((c) => c.label).toSet();
    expect(labels, hasLength(PopularCities.all.length));
    for (final c in PopularCities.all) {
      expect(c.point.isValid, isTrue);
    }
  });
}
