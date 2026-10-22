import 'dart:math' as math;

import 'package:finderly/dashboard/surprise_sheet.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

void main() {
  final places = [
    place('1', name: 'A', hours: 'Mo-Su 08:00-22:00'),
    place('2', name: 'B'),
    place('3', name: 'C'),
  ];

  test('returns null with nothing to pick from', () {
    expect(pickSurprise(const []), isNull);
  });

  test('never repeats the place just shown', () {
    final rng = math.Random(4);
    var last = places.first;
    for (var i = 0; i < 30; i++) {
      final next = pickSurprise(places, not: last, random: rng)!;
      expect(next, isNot(last));
      last = next;
    }
  });

  test('with one place, keeps showing it', () {
    expect(pickSurprise([places.first], not: places.first), places.first);
  });

  test('leans towards places that are open', () {
    final rng = math.Random(1);
    final noon = DateTime(2026, 12, 14, 12);
    var open = 0;
    for (var i = 0; i < 200; i++) {
      if (pickSurprise(places, random: rng, now: noon)!.id == '1') open++;
    }
    // 70% open-only plus a third of the rest is about 80%.
    expect(open, greaterThan(130));
  });
}
