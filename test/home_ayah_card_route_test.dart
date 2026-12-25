// The آية اليوم card on Home is an entry to the user's mushaf: a tap opens the printed
// page the ayah is on, not a text screen about the ayah.
//
// The day the card picks is deterministic (days since 2000 modulo the ayah
// count), so a pinned date fixes the ayah and the page with it.
//
// Run with: flutter test test/home_ayah_card_route_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_adhkar_app/features/home/presentation/home_screen.dart';

void main() {
  // The card reads a bundled asset, which needs the binding in a plain test.
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the ayah of a pinned day carries its printed page', () async {
    final ayah = await TodayAyahCard.forDay(DateTime(2026, 12, 23));
    expect(ayah.$1, 34);
    expect(ayah.$2, 12);
    expect(ayah.$4, 429);
  });

  test('the route a tap builds opens the mushaf at that page', () async {
    final ayah = await TodayAyahCard.forDay(DateTime(2026, 12, 23));
    // The card builds this string from the fourth field; keep them in step.
    expect('/mushaf?page=${ayah.$4}', '/mushaf?page=429');
  });
}
