import 'package:shared_preferences/shared_preferences.dart';

/// Which of today's prayers he has actually prayed.
///
/// The times on the card are the calculation's; this is the only thing on the
/// card that is his own record. It is stored per day under a date key, so
/// yesterday's ticks never leak into today and nothing has to be reset at
/// midnight: a new day simply has no entry.
class PrayedStore {
  const PrayedStore();

  static const List<String> prayerIds = [
    'fajr',
    'dhuhr',
    'asr',
    'maghrib',
    'isha',
  ];

  static String keyFor(DateTime day) =>
      'prayed_${day.year}-${day.month}-${day.day}';

  Future<Set<String>> read(DateTime day) async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(keyFor(day)) ?? const <String>[])
        .where(prayerIds.contains)
        .toSet();
  }

  /// Marks the prayer prayed, or takes the mark back. Returns the new set.
  Future<Set<String>> toggle(DateTime day, String prayer) async {
    final prefs = await SharedPreferences.getInstance();
    final current = (prefs.getStringList(keyFor(day)) ?? const <String>[])
        .where(prayerIds.contains)
        .toSet();
    if (!current.remove(prayer)) current.add(prayer);
    await prefs.setStringList(keyFor(day), current.toList());
    return current;
  }
}
