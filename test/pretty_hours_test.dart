import 'package:finderly/place/place_details.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('spells out days and splits rules into lines', () {
    expect(prettyHours('Mo-Fr 08:00-23:00; Sa,Su 10:00-22:00; PH off'), [
      'Mon–Fri 08:00–23:00',
      'Sat, Sun 10:00–22:00',
      'Public holidays closed',
    ]);
  });

  test('reads 24/7 as words', () {
    expect(prettyHours('24/7'), ['Open 24 hours, every day']);
  });
}
