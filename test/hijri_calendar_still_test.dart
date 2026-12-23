// The Hijri calendar, rendered at a phone's width so it can be judged as a
// picture: the grid, the Gregorian day under each Hijri day, today's ring, the
// occasion dots, and the month's occasion list.
//
// Two months are pinned so the render is the same picture every time: Rajab
// 1448 (today's month on the day this was built) and Ramadan 1448, which is the
// month with a marked first day and the white days after it.
//
// Run with: flutter test --update-goldens test/hijri_calendar_still_test.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_adhkar_app/core/theme/app_theme.dart';
import 'package:quran_adhkar_app/core/theme/islamic_background.dart';
import 'package:quran_adhkar_app/features/hijri/presentation/hijri_calendar_screen.dart';

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    loader.addFont(Future.value(
        ByteData.view(Uint8List.fromList(File(path).readAsBytesSync()).buffer)));
  }
  await loader.load();
}

Future<void> _loadFonts() async {
  await _loadFont('ScheherazadeNew', ['assets/fonts/ScheherazadeNew-Regular.ttf']);
  await _loadFont('Amiri', ['assets/fonts/Amiri-Regular.ttf']);
  await _loadFont('IBMPlexSansArabic', [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
  ]);
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) {
    final icons =
        File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) await _loadFont('MaterialIcons', [icons.path]);
  }
}

Widget _wrap(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: const Locale('ar'),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ar')],
      builder: (context, inner) => IslamicBackground(child: inner!),
      home: child,
    );

void main() {
  setUpAll(_loadFonts);

  Future<void> render(WidgetTester tester, DateTime date, String golden) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_wrap(HijriCalendarScreen(initialDate: date)));
    await tester.pumpAndSettle();
    // The whole app, not the Scaffold: the paper ground is painted by an
    // ancestor of the screen, so a Scaffold-only capture comes out on
    // transparency and the contrast cannot be judged.
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('goldens/$golden'));
  }

  testWidgets('Rajab 1448, the month of the day this was built',
      (tester) async {
    await render(tester, DateTime.utc(2026, 12, 23), 'hijri_calendar_390.png');
  });

  testWidgets('Ramadan 1448, with its first day and the white days',
      (tester) async {
    await render(
        tester, DateTime.utc(2027, 2, 20), 'hijri_calendar_ramadan_390.png');
  });

  testWidgets('a day tapped open', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_wrap(
        HijriCalendarScreen(initialDate: DateTime.utc(2026, 12, 23))));
    await tester.pumpAndSettle();
    // The cell is addressed by its Hijri day, not by its number on screen:
    // every day prints two numbers, so a text finder picks the wrong one.
    await tester.tap(find.byKey(const ValueKey('hijri-day-14')));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/hijri_day_sheet_390.png'));
  });
}
