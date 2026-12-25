import 'package:shared_preferences/shared_preferences.dart';

/// Which of today's prayers the user has actually prayed.
///
/// The times on the card are the calculation's; this is the only thing on the
/// card that is the user's own record. It is stored per day under a date key, so
/// yesterday's ticks never leak into today and nothing has to be reset at
/// midnight: a new day simply has no entry.
///
/// One key, one record. The prayer screen used to write its own key
/// (`prayer_done_<day>`) while the home card wrote `prayed_<day>`, so a mark
/// made on one screen was invisible on the other and looked like it had been
/// lost. The old key is folded in on first read and then removed, so nothing
/// the user already recorded disappears.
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

  /// The key the prayer screen wrote before the two were joined.
  static String legacyKeyFor(DateTime day) =>
      'prayer_done_${day.year}-${day.month}-${day.day}';

  Future<Set<String>> read(DateTime day) async {
    final prefs = await SharedPreferences.getInstance();
    final fresh = (prefs.getStringList(keyFor(day)) ?? const <String>[])
        .where(prayerIds.contains)
        .toSet();
    final legacy = (prefs.getStringList(legacyKeyFor(day)) ?? const <String>[])
        .where(prayerIds.contains)
        .toSet();
    if (legacy.isEmpty) return fresh;
    final merged = {...fresh, ...legacy};
    await prefs.setStringList(keyFor(day), merged.toList());
    await prefs.remove(legacyKeyFor(day));
    return merged;
  }

  /// Writes one prayer's record to the state the user picked, without touching the
  /// other four. This is what "edit the prayer I already marked" needs: the
  /// record never has to be taken away and put back to change it.
  Future<Set<String>> set(DateTime day, String prayer, bool prayed) async {
    final prefs = await SharedPreferences.getInstance();
    final current = (prefs.getStringList(keyFor(day)) ?? const <String>[])
        .where(prayerIds.contains)
        .toSet();
    if (prayed) {
      current.add(prayer);
    } else {
      current.remove(prayer);
    }
    await prefs.setStringList(keyFor(day), current.toList());
    return current;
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
