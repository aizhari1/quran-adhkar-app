import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/format/arabic_numbers.dart';
import '../hijri/data/hijri_month.dart';

/// Hands the home-screen widgets the next two months of dates.
///
/// The widgets are drawn by Android, not by Flutter, so they cannot ask this
/// app for a date. Writing the answers ahead of time means the card on the
/// launcher prints exactly the day the Hijri screen prints — both come from the
/// same Umm al-Qura call — and the widget never has to guess with a calendar of
/// its own. The keys are the plain `yyyy-MM-dd` of each Gregorian day; the
/// provider reads today's and ignores the rest.
class HijriWidgetCache {
  HijriWidgetCache._();

  /// The key the native side reads (`flutter.` is added by the plugin).
  static const key = 'hijri_days';

  /// Two months is longer than any stretch the app is likely to sit unopened
  /// before it is opened again, and the map costs a few kilobytes.
  static const days = 62;

  static Future<void> write() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final map = <String, Map<String, String>>{};
      for (var i = 0; i < days; i++) {
        final date = today.add(Duration(days: i));
        final hijri = hijriOf(date);
        map[_key(date)] = {
          'w': hijri.weekdayName,
          'h': '${arabicDigits(hijri.day)} ${hijri.monthName} '
              '${arabicDigits(hijri.year)} ه',
          'g': formatDayMonthArabic(date),
        };
      }
      await prefs.setString(key, jsonEncode(map));
    } catch (_) {
      // A widget without a date is better than an app that will not start.
    }
  }

  static String _key(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
