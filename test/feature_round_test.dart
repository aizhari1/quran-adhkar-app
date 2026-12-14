import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:quran_adhkar_app/core/routing/app_router.dart';
import 'package:quran_adhkar_app/features/progress/data/streak_store.dart';
import 'package:quran_adhkar_app/features/adhkar/presentation/adhkar_screen.dart';
import 'package:quran_adhkar_app/features/quran/data/recitation_repository.dart';
import 'package:quran_adhkar_app/main.dart';
import 'package:quran_adhkar_app/features/quran/khatma/data/khatma_prefs.dart';
import 'package:quran_adhkar_app/features/quran/khatma/presentation/khatma_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('khatma completion rejects a stale range and duplicate submission',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = KhatmaPrefs();
    final notifier = KhatmaNotifier(prefs);
    await Future<void>.delayed(Duration.zero);
    notifier.addPlan(name: 'ختمتي', totalDays: 30);
    final plan = notifier.state.plans.single;
    expect(notifier.completeWird(plan.id, expectedStart: 2), false);
    expect(notifier.completeWird(plan.id, expectedStart: 1), true);
    final updated = notifier.state.plans.single;
    expect(updated.completedPages, 21);
    expect(updated.wirdDoneToday, true);
    expect(notifier.completeWird(plan.id, expectedStart: 22), false);
    notifier.editPlan(plan.id, 'ورد العائلة', 60);
    expect(notifier.state.plans.single.completedPages, 21);
    expect(notifier.state.plans.single.wirdDoneToday, true);
    expect(notifier.state.plans.single.wirdDays.length, 1);
    await Future<void>.delayed(Duration.zero);
    notifier.dispose();
  });

  testWidgets('notification launch opens only the requested item',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(ProviderScope(
      overrides: [
        notificationLaunchRouteProvider.overrideWithValue('/adhkar/item/1001'),
        adhkarSectionsProvider.overrideWith((ref) async => const [
              AdhkarSection('أذكار الصباح', [
                AdhkarItem(
                    id: 1,
                    textArabic: 'morning-only',
                    repetition: 1,
                    source: '')
              ]),
              AdhkarSection('أذكار المساء', [
                AdhkarItem(
                    id: 1001,
                    textArabic: 'target-item',
                    repetition: 1,
                    source: ''),
                AdhkarItem(
                    id: 1002,
                    textArabic: 'other-item',
                    repetition: 1,
                    source: ''),
              ]),
            ])
      ],
      child: const QuranAdhkarApp(),
    ));
    await tester.pumpAndSettle();
    expect(find.text('الذكر'), findsOneWidget);
    expect(find.text('أذكار المساء'), findsOneWidget);
    expect(find.text('تذكير'), findsOneWidget);
    expect(find.text('target-item'), findsOneWidget);
    expect(find.text('other-item'), findsNothing);
    expect(find.text('أذكار الصباح'), findsNothing);
  });

  test(
      'widget and app rules count yesterday and make-up days, stopping at a gap',
      () async {
    final now = DateTime.now();
    String ago(int n) =>
        StreakStore.dayKey(DateTime(now.year, now.month, now.day - n));
    SharedPreferences.setMockInitialValues({
      'streak_wird': jsonEncode({ago(1): 1, ago(2): 2, ago(4): 1}),
    });
    expect(await StreakStore.currentStreak(StreakKind.wird), 2);
  });

  test(
      'page queue follows mushaf order across batches and excludes other clips',
      () async {
    final requested = <String?>[];
    final client = MockClient((request) async {
      final batch = request.url.queryParameters['page'];
      requested.add(batch);
      return http.Response(
          jsonEncode({
            'audio_files': batch == '1'
                ? [
                    {'verse_key': '1:2', 'url': 'voice/two.mp3'},
                    {'verse_key': '1:3', 'url': 'voice/three.mp3'}
                  ]
                : [
                    {'verse_key': '1:1', 'url': 'voice/one.mp3'}
                  ],
            'pagination': {'next_page': batch == '1' ? 2 : null},
          }),
          200);
    });
    final result = await RecitationRepository(client: client)
        .urlsForPage(2, 1, ['1:1', '1:2']);
    expect(requested, ['1', '2']);
    expect(result.map((uri) => uri.path), ['/voice/one.mp3', '/voice/two.mp3']);
  });

  test('does not play a partial page when an ayah is missing', () async {
    final client = MockClient((request) async => http.Response(
          '{"audio_files":[{"verse_key":"1:1","url":"one.mp3"}],"pagination":{"next_page":null}}',
          200,
        ));
    await expectLater(
        RecitationRepository(client: client).urlsForPage(2, 1, ['1:1', '1:2']),
        throwsStateError);
  });
}
