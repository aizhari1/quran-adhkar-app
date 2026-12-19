// شاشة الأذان at phone width, in the two themes and with the longest and
// shortest prayer names, so nothing overflows when the real one arrives.
//
// Run with: flutter test --update-goldens test/adhan_screen_still_test.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_adhkar_app/core/theme/app_theme.dart';
import 'package:quran_adhkar_app/features/adhan/presentation/adhan_screen.dart';
import 'package:quran_adhkar_app/features/adhkar/data/adhan_dua.dart';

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

Widget _wrap(Widget child, {required bool dark}) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: dark ? AppTheme.dark : AppTheme.light,
      locale: const Locale('ar'),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ar')],
      home: child,
    );

void main() {
  setUpAll(_loadFonts);

  testWidgets('the adhan screen, dark, long name and long reciter',
      (tester) async {
    String? dua;
    await tester.runAsync(() async {
      dua = await postAdhanDua();
    });
    expect(dua, isNotNull, reason: 'the post-adhan dua must come from the data');

    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(
      AdhanScreen(
        prayer: 'المغرب',
        at: DateTime(2026, 12, 19, 17, 12),
        place: 'الأستاذ، مصر',
        reciter: 'عبدالباسط عبدالصمد',
        hijriDate: AdhanScreen.hijriFor(DateTime(2026, 12, 19)),
        elapsed: const Duration(seconds: 41),
        total: const Duration(minutes: 3, seconds: 12),
        dua: dua,
      ),
      dark: true,
    ));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/adhan_screen_dark_maghrib.png'));
  });

  testWidgets('the adhan screen, dark, short name', (tester) async {
    String? dua;
    await tester.runAsync(() async {
      dua = await postAdhanDua();
    });
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(
      AdhanScreen(
        prayer: 'الفجر',
        at: DateTime(2026, 12, 19, 5, 3),
        place: 'القاهرة',
        reciter: 'ناصر القطامي',
        hijriDate: AdhanScreen.hijriFor(DateTime(2026, 12, 19)),
        elapsed: const Duration(seconds: 12),
        total: const Duration(minutes: 2, seconds: 30),
        dua: dua,
      ),
      dark: true,
    ));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/adhan_screen_dark_fajr.png'));
  });

  testWidgets('the adhan screen, light', (tester) async {
    String? dua;
    await tester.runAsync(() async {
      dua = await postAdhanDua();
    });
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(
      AdhanScreen(
        prayer: 'العصر',
        at: DateTime(2026, 12, 19, 15, 27),
        place: 'الأستاذ، مصر',
        reciter: 'مشاري راشد العفاسي',
        hijriDate: AdhanScreen.hijriFor(DateTime(2026, 12, 19)),
        elapsed: const Duration(minutes: 1, seconds: 5),
        total: const Duration(minutes: 3, seconds: 40),
        dua: dua,
      ),
      dark: false,
    ));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/adhan_screen_light_asr.png'));
  });
}
