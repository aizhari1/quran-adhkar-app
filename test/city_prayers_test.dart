import 'dart:io';
import 'dart:typed_data';

import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:quran_adhkar_app/core/theme/app_theme.dart';
import 'package:quran_adhkar_app/core/format/arabic_numbers.dart';
import 'package:quran_adhkar_app/core/time/city_clock.dart';
import 'package:quran_adhkar_app/features/city_prayers/data/month_table.dart';
import 'package:quran_adhkar_app/features/city_prayers/presentation/city_prayers_screen.dart';
import 'package:quran_adhkar_app/features/prayer_times/data/cities.dart';

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    loader.addFont(Future.value(
        ByteData.view(Uint8List.fromList(File(path).readAsBytesSync()).buffer)));
  }
  await loader.load();
}

Widget _wrap(Widget child) => ProviderScope(
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        locale: const Locale('ar'),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('ar')],
        home: child,
      ),
    );

void main() {
  setUpAll(() async {
    await _loadFont('Amiri', ['assets/fonts/Amiri-Regular.ttf']);
    await _loadFont('IBMPlexSansArabic', [
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Medium.ttf',
      'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
    ]);
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root != null) {
      final f = File(
          '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
      if (f.existsSync()) await _loadFont('MaterialIcons', [f.path]);
    }
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 25; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }
  }

  test('a month has a row per day, and the times run in order', () {
    final rows = monthRows(
      city: prayerCities.first,
      method: CalculationMethod.egyptian,
      madhab: Madhab.shafi,
      year: 2026,
      month: 12,
    );
    expect(rows.length, 31);
    expect(rows.first.date.day, 1);
    for (final row in rows) {
      expect(row.fajr.isBefore(row.dhuhr), isTrue);
      expect(row.dhuhr.isBefore(row.asr), isTrue);
      expect(row.asr.isBefore(row.maghrib), isTrue);
      expect(row.maghrib.isBefore(row.isha), isTrue);
    }
  });

  test('February in a leap year carries its twenty-ninth day', () {
    final rows = monthRows(
      city: prayerCities.first,
      method: CalculationMethod.egyptian,
      madhab: Madhab.shafi,
      year: 2028,
      month: 2,
    );
    expect(rows.length, 29);
  });

  test('a city abroad is read on its own clock', () {
    // Medina's Dhuhr is just after midday on Medina's clock. Read on a Cairo
    // phone's clock it lands an hour early, which is the bug this guards.
    final medina = prayerCities.firstWhere((c) => c.name == 'المدينة المنورة');
    final rows = monthRows(
      city: medina,
      method: CalculationMethod.egyptian,
      madhab: Madhab.shafi,
      year: 2026,
      month: 12,
    );
    final dhuhr = rows.first.dhuhr;
    expect(dhuhr.hour, 12, reason: 'Medina Dhuhr must be read on Medina time');
    expect(dhuhr.minute, 12);
    expect(dhuhr.hour, isNot(11));
  });

  test('Cairo comes out exactly as it did before', () {
    final cairo = prayerCities.firstWhere((c) => c.name == 'القاهرة');
    final rows = monthRows(
      city: cairo,
      method: CalculationMethod.egyptian,
      madhab: Madhab.shafi,
      year: 2026,
      month: 12,
    );
    final day = rows[13]; // 14 December 2026
    expect(day.fajr.hour, 5);
    expect(day.fajr.minute, 10);
    expect(day.dhuhr.hour, 11);
    expect(day.dhuhr.minute, 51);
    expect(day.maghrib.hour, 16);
    expect(day.maghrib.minute, 57);
  });

  test('a zone with daylight saving is right on both sides of the change', () {
    final summer = wallClock(DateTime.utc(2026, 7, 1, 12), 'Europe/London');
    final winter = wallClock(DateTime.utc(2026, 1, 1, 12), 'Europe/London');
    expect(summer.hour - winter.hour, 1,
        reason: 'July reads an hour ahead of January on the same UTC hour');
    // And through the table itself: the same month reads differently in July
    // and December because the clock moved, not because the sun did.
    final london = prayerCities.firstWhere((c) => c.name == 'لندن');
    List<DayTimes> month(int m) => monthRows(
          city: london,
          method: CalculationMethod.muslim_world_league,
          madhab: Madhab.shafi,
          year: 2026,
          month: m,
        );
    expect(month(7).first.maghrib.hour, greaterThanOrEqualTo(21));
    expect(month(12).first.maghrib.hour, lessThanOrEqualTo(16));
  });

  test('a time is formatted on the zone it is handed', () {
    // The same instant, two clocks: whatever this machine's zone is, Riyadh is
    // exactly three hours ahead of UTC, so the shift is the difference between
    // that and the device's own offset.
    final instant = DateTime(2026, 12, 1, 12, 12);
    final riyadhWall = wallClock(instant, 'Asia/Riyadh');
    // Converting zones keeps the instant and moves the clock, so the check is
    // on the wall-clock hour: Riyadh reads UTC + 3.
    expect(riyadhWall.hour, (instant.toUtc().hour + 3) % 24);
    expect(formatTimeArabic(instant, timeZone: 'Asia/Riyadh'),
        formatTimeArabic(riyadhWall));
    expect(formatTimeArabic(instant, timeZone: 'Asia/Riyadh'),
        isNot(formatTimeArabic(instant)));
  });

  testWidgets('the table at 360 with a long city name', (tester) async {
    SharedPreferences.setMockInitialValues(
        {'city_prayers_cities': 'المدينة المنورة|القاهرة'});
    tester.view.physicalSize = const Size(360 * 2, 780 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
        _wrap(CityPrayersScreen(today: DateTime(2026, 12, 14))));
    await settle(tester);

    expect(find.text('المدينة المنورة'), findsWidgets);
    expect(find.text('الفجر'), findsOneWidget);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/city_prayers_360.png'));

    // The add-city state.
    await tester.tap(find.text('إضافة مدينة'));
    await settle(tester);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/city_prayers_add_360.png'));
  });
}
