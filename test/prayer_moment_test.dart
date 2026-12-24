// The head's two states, and the instant they swap: a countdown and "its time
// has come" cannot both be true, so the flip happens at the prayer's own time.
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_adhkar_app/features/city_prayers/data/month_table.dart';
import 'package:quran_adhkar_app/features/home/data/prayer_moment.dart';

void main() {
  final day = DayTimes(
    date: DateTime(2026, 12, 24),
    fajr: DateTime(2026, 12, 24, 5, 10),
    dhuhr: DateTime(2026, 12, 24, 11, 47),
    asr: DateTime(2026, 12, 24, 14, 55),
    maghrib: DateTime(2026, 12, 24, 17, 3),
    isha: DateTime(2026, 12, 24, 18, 33),
  );

  test('before fajr the head names the prayer ahead, with time left', () {
    final m = prayerMoment(day, DateTime(2026, 12, 24, 4, 0));
    expect(m.due, isFalse);
    expect(m.name, 'الفجر');
    expect(m.title, startsWith('الفجر بعد'));
    expect(m.title, isNot(contains('حان')));
  });

  test('one second before fajr it is still ahead', () {
    final m = prayerMoment(day, DateTime(2026, 12, 24, 5, 9, 59));
    expect(m.due, isFalse);
    expect(m.name, 'الفجر');
  });

  test('at fajr exactly it flips, and the head says the time has come', () {
    final m = prayerMoment(day, DateTime(2026, 12, 24, 5, 10));
    expect(m.due, isTrue);
    expect(m.name, 'الفجر');
    expect(m.title, 'حان وقت الفجر');
    // and the line under it is the following prayer, not the same one
    expect(m.detail, startsWith('الظهر بعد'));
    expect(m.time, contains('٥:١٠'));
  });

  test('each of the five flips to itself at its own time, never before', () {
    final prayers = dayPrayers(day);
    for (var i = 0; i < prayers.length; i++) {
      final p = prayers[i];
      final before = prayerMoment(day, p.$2.subtract(const Duration(seconds: 1)));
      final at = prayerMoment(day, p.$2);
      // A second early the head is about the prayer before it, or — for fajr,
      // which has none — about fajr itself, still ahead and not yet due.
      if (i == 0) {
        expect(before.due, isFalse, reason: 'فجر was due before its time');
        expect(before.name, p.$1);
      } else {
        expect(before.name, isNot(p.$1),
            reason: '${p.$1} was named before its time arrived');
      }
      expect(at.due, isTrue, reason: '${p.$1} did not flip at its time');
      expect(at.name, p.$1);
      // And from that instant the countdown under it belongs to the next one.
      expect(at.detail, isNot(startsWith(p.$1)));
    }
  });

  test('after isha the next prayer is tomorrow\'s fajr', () {
    final m = prayerMoment(day, DateTime(2026, 12, 24, 22, 0));
    expect(m.due, isTrue);
    expect(m.name, 'العشاء');
    expect(m.detail, startsWith('الفجر بعد'));
  });

  test('a due head never carries its own countdown', () {
    final m = prayerMoment(day, DateTime(2026, 12, 24, 12, 0));
    expect(m.due, isTrue);
    expect(m.name, 'الظهر');
    expect(m.title, isNot(contains('بعد')));
    expect(m.detail, contains('بعد'));
  });
}
