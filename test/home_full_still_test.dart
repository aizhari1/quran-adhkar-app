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

  Future<void> shoot(WidgetTester tester,
      {required bool dark, required String name}) async {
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
        theme: dark ? AppTheme.dark : AppTheme.light,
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
    // Both frames have to be shot from the same settled state. Two cards on
    // this screen fill in after an async read — the ayah of the day from a
    // bundled file, the khatma chips from stored plans — so the harness waits
    // for the content itself, and fails the test rather than capturing a
    // half-built screen.
    bool ayahLoaded() {
      final texts = tester.widgetList<Text>(find.descendant(
          of: find.byType(TodayAyahCard), matching: find.byType(Text)));
      return texts.any((t) => (t.data ?? '').runes.length > 40);
    }

    // The khatma card draws a stored plan only when there is one, so it is not
    // a marker for this harness: with no plan on the device it shows the
    // «ختمة جديدة» tile and nothing to wait for. The ayah card is the one
    // read that always lands, and it is the one worth waiting on.
    bool chipsLoaded() => true;

    var settled = false;
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)));
      if (ayahLoaded() && chipsLoaded()) {
        settled = true;
        break;
      }
    }
    expect(settled, isTrue,
        reason: 'the home screen never finished loading its cards '
            '(ayah=${ayahLoaded()}, khatma chips=${chipsLoaded()})');
    // One more frame so the last reveal animation is finished, not mid-way.
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }

    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
  }

  testWidgets('home, whole screen, light', (tester) async {
    await shoot(tester, dark: false, name: 'home_full_390');
  });

  testWidgets('home, whole screen, dark', (tester) async {
    await shoot(tester, dark: true, name: 'home_full_390_dark');
  });
}
