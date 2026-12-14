import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// What happened on one day.
enum DayState {
  /// Nothing recorded: a day to make up, not a broken chain.
  missed,

  /// Done on the day itself.
  done,

  /// Done later, as make-up. Counts towards the chain and says so.
  madeUp,
}

/// One kind of daily habit the app keeps a chain for.
enum StreakKind { wird, tasbeeh }

/// The chain of days for the wird and the tasbeeh.
///
/// Missed days are stored as nothing at all rather than as a failure: the point
/// of the screen is that a gap can be filled, so an empty day is a thing to do,
/// not a thing that ended the run.
class StreakStore {
  static String _key(StreakKind kind) => 'streak_${kind.name}';

  static String dayKey(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  static Future<Map<String, int>> _read(StreakKind kind) async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_key(kind));
    if (raw == null || raw.isEmpty) return {};
    try {
      return (jsonDecode(raw) as Map<String, dynamic>)
          .map((k, v) => MapEntry(k, v as int));
    } catch (_) {
      return {};
    }
  }

  static Future<void> mark(
      StreakKind kind, DateTime day, DayState state) async {
    final p = await SharedPreferences.getInstance();
    final map = await _read(kind);
    final key = dayKey(day);
    if (state == DayState.missed) {
      map.remove(key);
    } else {
      map[key] = state == DayState.done ? 1 : 2;
    }
    await p.setString(_key(kind), jsonEncode(map));
  }

  static Future<DayState> stateOf(StreakKind kind, DateTime day) async {
    final map = await _read(kind);
    switch (map[dayKey(day)]) {
      case 1:
        return DayState.done;
      case 2:
        return DayState.madeUp;
      default:
        return DayState.missed;
    }
  }

  /// The days to show, oldest first, ending today.
  static Future<List<(DateTime, DayState)>> lastDays(StreakKind kind,
      {int days = 14}) async {
    final map = await _read(kind);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final out = <(DateTime, DayState)>[];
    for (var i = days - 1; i >= 0; i--) {
      final d = DateTime(today.year, today.month, today.day - i);
      final v = map[dayKey(d)];
      out.add((
        d,
        v == 1
            ? DayState.done
            : v == 2
                ? DayState.madeUp
                : DayState.missed
      ));
    }
    return out;
  }

  static Future<int> currentStreak(StreakKind kind) async {
    final map = await _read(kind);
    final now = DateTime.now();
    bool completed(int offset) {
      final date = DateTime(now.year, now.month, now.day - offset);
      final state = map[dayKey(date)];
      return state == 1 || state == 2;
    }

    final start = completed(0) ? 0 : 1;
    var streak = 0;
    while (streak < map.length && completed(start + streak)) {
      streak++;
    }
    return streak;
  }

  /// Consecutive days ending today, or ending yesterday when today is still
  /// open. A make-up day holds the chain together exactly like a real one.
  static int streakOf(List<(DateTime, DayState)> days) {
    var run = 0;
    for (var i = days.length - 1; i >= 0; i--) {
      final state = days[i].$2;
      final isToday = i == days.length - 1;
      if (state != DayState.missed) {
        run++;
        continue;
      }
      if (isToday) continue; // today is not over yet
      break;
    }
    return run;
  }

  static int missedCount(List<(DateTime, DayState)> days) =>
      days.where((d) => d.$2 == DayState.missed).length;
}
