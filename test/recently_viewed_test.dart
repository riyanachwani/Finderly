import 'package:finderly/models/place.dart';
import 'package:finderly/models/place_category.dart';
import 'package:finderly/state/recently_viewed.dart';
import 'package:finderly/utils/geo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Place place(String id) => Place(
      id: id,
      name: 'Place $id',
      category: PlaceCategory.cafe,
      location: const GeoPoint(22.75, 75.89),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('newest first, no duplicates', () async {
    final recent = RecentlyViewed();
    await recent.add(place('a'));
    await recent.add(place('b'));
    await recent.add(place('a'));
    expect(recent.places.map((p) => p.id), ['a', 'b']);
  });

  test('keeps at most maxItems', () async {
    final recent = RecentlyViewed();
    for (var i = 0; i < RecentlyViewed.maxItems + 3; i++) {
      await recent.add(place('$i'));
    }
    expect(recent.places, hasLength(RecentlyViewed.maxItems));
    expect(recent.places.first.id, '${RecentlyViewed.maxItems + 2}');
  });

  test('survives a restart and can be cleared', () async {
    await (RecentlyViewed()).add(place('x'));
    final again = RecentlyViewed();
    await again.load();
    expect(again.places.single.name, 'Place x');
    await again.clear();
    final cleared = RecentlyViewed();
    await cleared.load();
    expect(cleared.places, isEmpty);
  });
}
