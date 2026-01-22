/// Reads OpenStreetMap `opening_hours` values well enough to say whether a
/// place is open right now.
///
/// Handles the forms most places use: `24/7`, day ranges and lists
/// (`Mo-Fr`, `Sa,Su`), several time spans (`10:00-14:00,18:00-23:00`),
/// spans past midnight (`18:00-02:00`) and `off` / `closed`. Later rules
/// replace earlier ones for the same day, as in OpenStreetMap. Anything else
/// (public holidays, months, week numbers) makes the result unknown rather
/// than guessed.
class OpeningHours {
  OpeningHours._(this._week, this.alwaysOpen);

  static const _days = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];

  /// Minutes-from-midnight spans for each weekday, Monday first. An end past
  /// 1440 runs into the next day.
  final List<List<_Span>> _week;
  final bool alwaysOpen;

  /// Parses [raw], or returns null when the value uses rules not handled
  /// here.
  static OpeningHours? tryParse(String? raw) {
    final text = raw?.trim();
    if (text == null || text.isEmpty) return null;
    if (text == '24/7') return OpeningHours._(_emptyWeek(), true);

    final week = _emptyWeek();
    for (final rule in text.split(';')) {
      final r = rule.trim();
      if (r.isEmpty) continue;
      // Public and school holiday rules can't be checked without a
      // calendar, so the regular week stands.
      if (r.startsWith('PH') || r.startsWith('SH')) continue;
      final match = RegExp(r'^((?:[A-Z][a-z](?:-[A-Z][a-z])?,?)+)?\s*(.*)$')
          .firstMatch(r);
      if (match == null) return null;
      final dayPart = match.group(1);
      final timePart = match.group(2)!.trim();

      final days = dayPart == null ? List.generate(7, (i) => i) : _parseDays(dayPart);
      if (days == null || days.isEmpty) return null;

      List<_Span> spans;
      final lower = timePart.toLowerCase();
      if (lower == 'off' || lower == 'closed') {
        spans = const [];
      } else if (timePart.isEmpty || timePart == '00:00-24:00') {
        spans = const [_Span(0, 1440)];
      } else {
        final parsed = _parseSpans(timePart);
        if (parsed == null) return null;
        spans = parsed;
      }
      for (final d in days) {
        week[d] = spans;
      }
    }
    return OpeningHours._(week, false);
  }

  static List<List<_Span>> _emptyWeek() => List.generate(7, (_) => const []);

  static List<int>? _parseDays(String text) {
    final result = <int>{};
    for (final part in text.split(',')) {
      if (part.isEmpty) continue;
      final ends = part.split('-');
      final from = _days.indexOf(ends.first);
      final to = _days.indexOf(ends.last);
      if (from < 0 || to < 0) return null;
      var d = from;
      while (true) {
        result.add(d);
        if (d == to) break;
        d = (d + 1) % 7;
      }
    }
    return result.toList();
  }

  static List<_Span>? _parseSpans(String text) {
    final spans = <_Span>[];
    for (final part in text.split(',')) {
      final m = RegExp(r'^(\d{1,2}):(\d{2})-(\d{1,2}):(\d{2})\+?$')
          .firstMatch(part.trim());
      if (m == null) return null;
      final start = int.parse(m.group(1)!) * 60 + int.parse(m.group(2)!);
      var end = int.parse(m.group(3)!) * 60 + int.parse(m.group(4)!);
      if (start > 1440 || end > 1440 * 2) return null;
      if (end <= start) end += 1440;
      spans.add(_Span(start, end));
    }
    return spans;
  }

  /// Whether the place is open at [time], and when that changes.
  OpenStatus statusAt(DateTime time) {
    if (alwaysOpen) return const OpenStatus(true, alwaysOpen: true);
    final day = time.weekday - 1;
    final minute = time.hour * 60 + time.minute;

    // Spans that started yesterday and run past midnight.
    final yesterday = (day + 6) % 7;
    for (final s in _week[yesterday]) {
      if (s.end > 1440 && minute < s.end - 1440) {
        return OpenStatus(true, changesAt: _clock(s.end - 1440));
      }
    }
    for (final s in _week[day]) {
      if (minute >= s.start && minute < s.end) {
        return OpenStatus(true,
            changesAt: s.end >= 1440 && s.end - 1440 == 0
                ? 'midnight'
                : _clock(s.end % 1440));
      }
    }
    final later = _week[day].where((s) => s.start > minute).toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    if (later.isNotEmpty) {
      return OpenStatus(false, changesAt: _clock(later.first.start));
    }
    final tomorrow = _week[(day + 1) % 7];
    if (tomorrow.isNotEmpty) {
      final first = tomorrow.map((s) => s.start).reduce((a, b) => a < b ? a : b);
      return OpenStatus(false,
          changesAt: '${_clock(first)} tomorrow');
    }
    return const OpenStatus(false);
  }

  static String _clock(int minutes) {
    final h = minutes ~/ 60 % 24;
    final m = minutes % 60;
    final hour12 = h % 12 == 0 ? 12 : h % 12;
    final suffix = h < 12 ? 'AM' : 'PM';
    return m == 0
        ? '$hour12 $suffix'
        : '$hour12:${m.toString().padLeft(2, '0')} $suffix';
  }
}

class _Span {
  const _Span(this.start, this.end);
  final int start;
  final int end;
}

/// Whether a place is open, and the time that next changes, ready to show.
class OpenStatus {
  const OpenStatus(this.isOpen, {this.changesAt, this.alwaysOpen = false});

  final bool isOpen;

  /// When it closes (if open) or opens (if closed), e.g. "11 PM".
  final String? changesAt;
  final bool alwaysOpen;

  /// Short label such as "Open · till 11 PM" or "Closed · opens 8 AM".
  String get label {
    if (alwaysOpen) return 'Open 24 hours';
    if (isOpen) return changesAt == null ? 'Open now' : 'Open · till $changesAt';
    return changesAt == null ? 'Closed today' : 'Closed · opens $changesAt';
  }
}
