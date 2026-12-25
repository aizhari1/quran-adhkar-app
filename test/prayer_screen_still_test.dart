// The prayer screen, whole, at 390 in Cairo time. It reads the same fixed
// place as the home still, so the two screens agree on the clock.
//
// Run with: flutter test --update-goldens test/prayer_screen_still_test.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:quran_adhkar_app/core/theme/app_theme.dart';
import 'package:quran_adhkar_app/core/theme/islamic_background.dart';
import 'package:quran_adhkar_app/features/prayer_times/presentation/prayer_times_screen.dart';
import 'package:quran_adhkar_app/features/settings/presentation/settings_screen.dart';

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

  // Home asks the settings notifier to reschedule the adhkar alarms as soon as
  // it loads, and that reaches the notifications plugin, which has no
  // implementation under `flutter test`. The card is what is being looked at
  // here, not the alarm, so the channel answers with nothing.
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(channel, (call) async => true);

  testWidgets('prayer screen, whole screen', (tester) async {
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
        // The real notifier with a fixed place: it never asks the platform
        // for a location because setLocation is handed one.
        prayerTimesProvider.overrideWith((ref) => PrayerTimesNotifier(
              ref.read(appSettingsProvider),
            )..setLocation(30.7865, 31.0004, 'طنطا، الغربية')),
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
        home: const PrayerTimesScreen(),
      ),
    ));
    await tester.pump();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 800));
    });
    await tester.pump();
    // The cards reveal one after another, so the clock has to move past the
    // last one's delay or the still catches them still invisible.
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }

    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/prayer_screen_390.png'));
  });

  // The edit sheet over the real screen, not over a blank page: a still of a
  // sheet floating on an empty grey field says nothing about how it lands on
  // the card the user actually taps.
  testWidgets('editing a marked prayer', (tester) async {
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
        prayerTimesProvider.overrideWith((ref) => PrayerTimesNotifier(
              ref.read(appSettingsProvider),
            )..setLocation(30.7865, 31.0004, 'طنطا، الغربية')),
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
        home: const PrayerTimesScreen(),
      ),
    ));
    await tester.pump();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 800));
    });
    await tester.pump();
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }

    // Mark الفجر, then tap the same prayer again: the second tap edits the
    // record instead of taking it away.
    await tester.tap(find.byTooltip('سجّل صلاة الفجر'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byTooltip('عدّل تسجيل الفجر'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/prayer_mark_sheet_390.png'));
  });
}
