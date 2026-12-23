// The whole Home screen as it actually is, rendered at a phone's width.
//
// The existing home stills only render one card, because the rest of Home
// starts the adhkar alarm schedule and asks the platform for a location when it
// loads. Here the prayer times are handed a fixed state and the alarm is left
// out of the way, so the screen can be judged as a screen: the order of the
// cards, the space between them, and whether the page reads as one thing.
//
// Run with: flutter test --update-goldens test/home_full_still_test.dart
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
import 'package:quran_adhkar_app/core/theme/islamic_background.dart';
import 'package:quran_adhkar_app/features/home/presentation/home_screen.dart';
import 'package:quran_adhkar_app/features/prayer_times/presentation/prayer_times_screen.dart';

/// Prayer times as the screen reads them on a phone that already knows where it
/// is: Tanta, and a mid-afternoon moment so the next prayer is العصر.
class _FixedPrayerTimes extends StateNotifier<PrayerTimesState> {
  _FixedPrayerTimes()
      : super(PrayerTimesState(
          date: DateTime.now(),
          coordinates: Coordinates(30.7865, 31.0004),
          cityName: 'طنطا، الغربية',
          times: PrayerTimes(
            Coordinates(30.7865, 31.0004),
            DateComponents.from(DateTime.now()),
            CalculationMethod.egyptian.getParameters(),
          ),
        ));
}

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

void main() {
  setUpAll(_loadFonts);

  testWidgets('home, whole screen', (tester) async {
    SharedPreferences.setMockInitialValues({
      'lat': 30.7865,
      'lng': 31.0004,
      'place': 'طنطا، الغربية',
      'last_page': 586,
    });
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(ProviderScope(
      overrides: [
        prayerTimesProvider.overrideWith((ref) => _FixedPrayerTimes()),
      ],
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
        builder: (context, inner) => IslamicBackground(child: inner!),
        home: const HomeScreen(),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/home_full_390.png'));
  });
}
