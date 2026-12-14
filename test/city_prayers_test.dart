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
