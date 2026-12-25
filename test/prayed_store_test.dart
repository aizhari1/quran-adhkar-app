// What the prayer card records: which of today's five the user has prayed.
//
// The times on the card belong to the calculation. This is the user's own record, so
// the tests are about it being the user's, per day, and reversible.
//
// Run with: flutter test test/prayed_store_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:quran_adhkar_app/features/prayer_times/data/prayed_store.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a fresh day has nothing marked', () async {
    final prayed = await const PrayedStore().read(DateTime(2026, 12, 23));
    expect(prayed, isEmpty);
  });

  test('a tap marks a prayer, a second tap takes it back', () async {
    const store = PrayedStore();
    final day = DateTime(2026, 12, 23);
    expect(await store.toggle(day, 'fajr'), {'fajr'});
    expect(await store.read(day), {'fajr'});
    expect(await store.toggle(day, 'fajr'), isEmpty);
    expect(await store.read(day), isEmpty);
  });

  test('marks do not leak into the next day', () async {
    const store = PrayedStore();
    await store.toggle(DateTime(2026, 12, 23), 'isha');
    expect(await store.read(DateTime(2026, 12, 23)), {'isha'});
    expect(await store.read(DateTime(2026, 12, 24)), isEmpty);
  });

  test('only the five prayers are kept', () async {
    const store = PrayedStore();
    final day = DateTime(2026, 12, 23);
    SharedPreferences.setMockInitialValues({
      PrayedStore.keyFor(day): ['fajr', 'sunrise', 'nonsense'],
    });
    expect(await store.read(day), {'fajr'});
  });
}
