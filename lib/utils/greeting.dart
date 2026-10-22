/// A friendly hello that fits the time of day.
String greetingFor(DateTime time, {String? name}) {
  final who = name == null || name.isEmpty ? 'explorer' : name;
  final h = time.hour;
  if (h >= 5 && h < 12) return 'Good morning, $who';
  if (h >= 12 && h < 17) return 'Good afternoon, $who';
  if (h >= 17 && h < 22) return 'Good evening, $who';
  return 'Late night cravings, $who?';
}
