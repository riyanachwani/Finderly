import 'package:finderly/services/favorites_sync.dart';
import 'package:finderly/state/favorites_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fixtures.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('toggles places and keeps the newest first', () async {
    final favs = FavoritesController();
    await favs.load();
    expect(await favs.toggle(place('a')), isTrue);
    expect(await favs.toggle(place('b')), isTrue);
    expect(favs.places.map((p) => p.id), ['b', 'a']);
    expect(await favs.toggle(place('a')), isFalse);
    expect(favs.contains(place('a')), isFalse);
    expect(favs.count, 1);
  });

  test('saves to and loads from the device', () async {
    final first = FavoritesController();
    await first.load();
    await first.toggle(place('a', name: 'Brew Lane'));
    await first.toggle(place('b'));

    final second = FavoritesController();
    await second.load();
    expect(second.isLoaded, isTrue);
    expect(second.places.map((p) => p.id), ['b', 'a']);
    expect(second.places.last.name, 'Brew Lane');
  });

  test('notifies listeners on change', () async {
    final favs = FavoritesController();
    var notified = 0;
    favs.addListener(() => notified++);
    await favs.toggle(place('a'));
    await favs.remove(place('a'));
    await favs.remove(place('a'));
    expect(notified, 2);
  });

  test('skips unreadable saved data', () {
    expect(FavoritesController.decode('not json'), isEmpty);
    expect(FavoritesController.decode('{"a":1}'), isEmpty);
    final encoded = FavoritesController.encode([place('a')]);
    final withJunk = encoded.replaceFirst('[', '[{"id":1},');
    expect(FavoritesController.decode(withJunk).single.id, 'a');
  });

  group('FavoritesSync.merge', () {
    test('keeps device places first and adds cloud-only ones', () async {
      final merged = FavoritesSync.merge(
        local: [place('b'), place('a')],
        remote: [place('a', name: 'Old name'), place('c')],
      );
      final favs = FavoritesController();
      await favs.replaceAll(merged);
      expect(favs.places.map((p) => p.id), ['b', 'a', 'c']);
      expect(favs.places[1].name, 'Place a');
    });

    test('decodes cloud data defensively', () {
      expect(FavoritesSync.decodeRemote(null), isEmpty);
      expect(FavoritesSync.decodeRemote([place('a').toJson(), 'junk']),
          hasLength(1));
    });
  });
}
