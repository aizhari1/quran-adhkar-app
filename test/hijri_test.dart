// The Hijri calendar's own arithmetic: where a month starts, how long it runs,
// and which days carry an occasion.
//
// Two of these are anchors from outside the app, so the calendar cannot drift
// away from the printed one without a test failing:
//   23 December 2026  = 14 Rajab 1448
//   1 Ramadan 1448    = 8 February 2027
// Both are Umm al-Qura, which is what the app uses for Ramadan and the Eids.
//
// Run with: flutter test test/hijri_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_adhkar_app/features/hijri/data/hijri_month.dart';

void main() {
  test('today reads as the printed calendar reads it', () {
    final day = hijriOf(DateTime.utc(2026, 12, 23));
    expect(day.year, 1448);
    expect(day.month, 7);
    expect(day.day, 14);
    expect(day.monthName, 'رجب');
  });

  test('the first of Ramadan 1448 lands on 8 February 2027', () {
    final first = firstDayOfHijriMonth(1448, 9);
    expect(first, DateTime.utc(2027, 2, 8));
  });

  test('Eid al-Fitr 1448 lands on 9 March 2027, so Ramadan runs 29 days', () {
    expect(firstDayOfHijriMonth(1448, 10), DateTime.utc(2027, 3, 9));
    expect(daysOfHijriMonth(1448, 9).length, 29);
  });

  test('every month runs 29 or 30 days, in one unbroken run', () {
    for (var month = 1; month <= 12; month++) {
      final days = daysOfHijriMonth(1448, month);
      expect(days.length, anyOf(29, 30), reason: 'month $month');
      expect(days.first.day, 1);
      for (var i = 0; i < days.length; i++) {
        expect(days[i].month, month);
        expect(days[i].year, 1448);
        expect(days[i].day, i + 1);
        expect(days[i].date, days.first.date.add(Duration(days: i)));
      }
    }
  });

  test('a Hijri year is 354 or 355 days', () {
    final total = [
      for (var month = 1; month <= 12; month++)
        daysOfHijriMonth(1448, month).length
    ].fold<int>(0, (a, b) => a + b);
    expect(total, anyOf(354, 355));
  });

  test('the months join with no gap and no repeat', () {
    for (var month = 1; month < 12; month++) {
      final end = daysOfHijriMonth(1448, month).last.date;
      final next = firstDayOfHijriMonth(1448, month + 1);
      expect(next, end.add(const Duration(days: 1)), reason: 'month $month');
    }
  });

  test('stepping months rolls the year over', () {
    expect(stepHijriMonth((year: 1448, month: 12), 1), (year: 1449, month: 1));
    expect(stepHijriMonth((year: 1448, month: 1), -1), (year: 1447, month: 12));
  });

  test('the occasions are the days the calendar fixes', () {
    expect(occasionOn(1, 1), 'رأس السنة الهجرية');
    expect(occasionOn(1, 9), 'تاسوعاء');
    expect(occasionOn(1, 10), 'عاشوراء');
    expect(occasionOn(9, 1), 'بداية رمضان');
    expect(occasionOn(10, 1), 'عيد الفطر');
    expect(occasionOn(12, 9), 'يوم عرفة');
    expect(occasionOn(12, 10), 'عيد الأضحى');
    expect(occasionOn(7, 13), 'الأيام البيض');
    expect(occasionOn(7, 16), isNull);
  });

  test('the two Eids are not days to fast', () {
    expect(fastingNoteOn(10, 1), contains('لا يُصام'));
    expect(fastingNoteOn(12, 10), contains('لا يُصام'));
    expect(fastingNoteOn(9, 3), 'صيام رمضان');
  });

  test('the white days fold into one row of three', () {
    final occasions = occasionsOfMonth(1448, 7);
    final white = occasions.where((o) => o.title == 'الأيام البيض').toList();
    expect(white.length, 1);
    expect(white.single.days, [13, 14, 15]);
    expect(white.single.dayLabel, '13–15');
  });

  test('Ramadan carries its first day as an occasion', () {
    final occasions = occasionsOfMonth(1448, 9);
    expect(occasions.first.title, 'بداية رمضان');
    expect(occasions.first.days, [1]);
  });

  test('a month with no fixed occasion still has the white days', () {
    final occasions = occasionsOfMonth(1448, 4);
    expect(occasions.map((o) => o.title), ['الأيام البيض']);
  });
}
