import 'package:finderly/utils/opening_hours.dart';
import 'package:flutter_test/flutter_test.dart';

// 14 Dec 2026 is a Monday.
DateTime at(int weekdayOffset, int hour, [int minute = 0]) =>
    DateTime(2026, 12, 14 + weekdayOffset, hour, minute);

void main() {
  test('24/7 is always open', () {
    final s = OpeningHours.tryParse('24/7')!.statusAt(at(0, 3));
    expect(s.isOpen, isTrue);
    expect(s.label, 'Open 24 hours');
  });

  test('daily range open and closed', () {
    final h = OpeningHours.tryParse('Mo-Su 08:00-23:00')!;
    expect(h.statusAt(at(0, 12)).label, 'Open · till 11 PM');
    expect(h.statusAt(at(0, 7, 30)).label, 'Closed · opens 8 AM');
    expect(h.statusAt(at(0, 23, 30)).label, 'Closed · opens 8 AM tomorrow');
  });

  test('weekday and weekend rules', () {
    final h = OpeningHours.tryParse('Mo-Fr 09:00-18:00; Sa 10:00-14:00; Su off')!;
    expect(h.statusAt(at(2, 10)).isOpen, isTrue);
    expect(h.statusAt(at(5, 15)).isOpen, isFalse);
    expect(h.statusAt(at(6, 12)).label, 'Closed · opens 9 AM tomorrow');
  });

  test('split shifts', () {
    final h = OpeningHours.tryParse('Mo-Su 11:00-15:00,19:00-23:30')!;
    expect(h.statusAt(at(0, 16)).label, 'Closed · opens 7 PM');
    expect(h.statusAt(at(0, 20)).label, 'Open · till 11:30 PM');
  });

  test('spans past midnight carry into the next day', () {
    final h = OpeningHours.tryParse('Mo-Su 18:00-02:00')!;
    expect(h.statusAt(at(1, 1)).label, 'Open · till 2 AM');
    expect(h.statusAt(at(1, 3)).isOpen, isFalse);
  });

  test('open until midnight', () {
    final h = OpeningHours.tryParse('Mo-Su 06:00-24:00')!;
    expect(h.statusAt(at(0, 22)).label, 'Open · till midnight');
  });

  test('day lists and wrap-around ranges', () {
    final h = OpeningHours.tryParse('Sa,Su 10:00-20:00')!;
    expect(h.statusAt(at(5, 11)).isOpen, isTrue);
    expect(h.statusAt(at(0, 11)).isOpen, isFalse);
    final wrap = OpeningHours.tryParse('Fr-Mo 10:00-20:00')!;
    expect(wrap.statusAt(at(6, 11)).isOpen, isTrue);
    expect(wrap.statusAt(at(2, 11)).isOpen, isFalse);
  });

  test('later rules replace earlier ones', () {
    final h = OpeningHours.tryParse('Mo-Su 09:00-21:00; We off')!;
    expect(h.statusAt(at(2, 12)).isOpen, isFalse);
    expect(h.statusAt(at(3, 12)).isOpen, isTrue);
  });

  test('holiday rules are skipped', () {
    final h = OpeningHours.tryParse('Mo-Su 09:00-22:00; PH off')!;
    expect(h.statusAt(at(0, 10)).isOpen, isTrue);
  });

  test('unsupported or empty values give null', () {
    expect(OpeningHours.tryParse(null), isNull);
    expect(OpeningHours.tryParse(''), isNull);
    expect(OpeningHours.tryParse('Jan-Mar Mo-Fr 09:00-17:00'), isNull);
    expect(OpeningHours.tryParse('sunrise-sunset'), isNull);
  });
}
