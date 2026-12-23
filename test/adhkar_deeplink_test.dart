// The adhkar card on Home says which set it is — أذكار الصباح or أذكار المساء —
// so a tap has to land on that set's adhkar, not on the index of every
// category. It landed on the index: the route was '/adhkar' with no set, and
// the screen only opens a set when the route names it.
//
// Two things are checked here, because either one alone can pass while the tap
// still goes to the wrong place:
//   1. the route the card builds names the set for the time of day;
//   2. that route, run through the real router, opens the set's own adhkar and
//      not the index.
//
// Run with: flutter test test/adhkar_deeplink_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:quran_adhkar_app/core/routing/app_router.dart';
import 'package:quran_adhkar_app/features/adhkar/presentation/adhkar_screen.dart';
import 'package:quran_adhkar_app/features/home/presentation/home_screen.dart';
import 'package:quran_adhkar_app/main.dart';

void main() {
  test('the card names the set for the time of day', () {
    expect(adhkarRouteFor(6), '/adhkar?set=morning');
    expect(adhkarRouteFor(14), '/adhkar?set=morning');
    expect(adhkarRouteFor(15), '/adhkar?set=evening');
    expect(adhkarRouteFor(22), '/adhkar?set=evening');
  });

  for (final (hour, set, title, item) in [
    (7, 'morning', 'أذكار الصباح', 'morning-dhikr'),
    (20, 'evening', 'أذكار المساء', 'evening-dhikr'),
  ]) {
    testWidgets('$set opens that set, not the index', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(ProviderScope(
        overrides: [
          notificationLaunchRouteProvider
              .overrideWithValue(adhkarRouteFor(hour)),
          adhkarSectionsProvider.overrideWith((ref) async => const [
                AdhkarSection('أذكار الصباح', [
                  AdhkarItem(
                      id: 0,
                      textArabic: 'morning-dhikr',
                      repetition: 1,
                      source: '')
                ]),
                AdhkarSection('أذكار المساء', [
                  AdhkarItem(
                      id: 1000,
                      textArabic: 'evening-dhikr',
                      repetition: 1,
                      source: '')
                ]),
              ]),
        ],
        child: const QuranAdhkarApp(),
      ));
      await tester.pumpAndSettle();

      // The set's own adhkar, under the set's own title.
      expect(find.text(item), findsOneWidget);
      expect(find.text(title), findsOneWidget);

      // Not the index: its heading and its search entry belong to the list.
      expect(find.text('جميع الأبواب'), findsNothing);
      expect(find.text('ابحث في الأبواب والأذكار'), findsNothing);

      // And not the other set.
      expect(find.text(set == 'morning' ? 'evening-dhikr' : 'morning-dhikr'),
          findsNothing);
    });
  }
}
