// آية اليوم has to change with the day, and only with the day: the same date
// gives the same ayah on every launch, and two days running never give the
// same one.
//
// The day is counted on the calendar date in UTC. Counted in local time, the
// duration carried the clock change with it, so a summer day in Egypt came out
// one short: one day repeated the ayah before it and another skipped one.
//
// Run with: flutter test test/home_ayah_card_day_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_adhkar_app/features/home/presentation/home_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a day is one number, and the next day is the next number', () {
    var day = DateTime(2026, 4, 20);
    for (var i = 0; i < 12; i++) {
      final next = DateTime(day.year, day.month, day.day + 1);
      expect(TodayAyahCard.dayNumber(next), TodayAyahCard.dayNumber(day) + 1,
          reason: '$day -> $next');
      day = next;
    }
  });

  test('the time of day does not move which ayah a day gets', () {
    expect(TodayAyahCard.dayNumber(DateTime(2026, 12, 23, 0, 5)),
        TodayAyahCard.dayNumber(DateTime(2026, 12, 23, 23, 55)));
  });

  test('two days running never give the same ayah', () async {
    final today = await TodayAyahCard.forDay(DateTime(2026, 12, 26));
    final tomorrow = await TodayAyahCard.forDay(DateTime(2026, 12, 27));
    expect(today, isNot(tomorrow));
    expect(today.$1, 34);
    expect(today.$2, 15);
    expect(tomorrow.$2, 16);
  });

  test('the same day gives the same ayah twice over', () async {
    final first = await TodayAyahCard.forDay(DateTime(2026, 12, 26));
    final again = await TodayAyahCard.forDay(DateTime(2026, 12, 26, 21, 30));
    expect(first, again);
  });
}
