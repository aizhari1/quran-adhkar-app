// The screens that had no still: the ones a reader reaches from the home page
// or the drawer and that nothing was looking at.
//
// Run with: flutter test --update-goldens test/screens_still_test.dart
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
import 'package:quran_adhkar_app/features/content_filter/presentation/content_filter_screen.dart';
import 'package:quran_adhkar_app/features/hijri/presentation/hijri_calendar_screen.dart';
import 'package:quran_adhkar_app/features/progress/presentation/streak_screen.dart';
import 'package:quran_adhkar_app/features/qibla/data/compass.dart';
import 'package:quran_adhkar_app/features/qibla/presentation/qibla_screen.dart';
import 'package:quran_adhkar_app/features/settings/presentation/adhan_settings_screen.dart';
import 'package:quran_adhkar_app/features/tasbeeh/presentation/tasbeeh_screen.dart';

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
  await _loadFont('UthmanicHafs', ['assets/fonts/UthmanicHafs.ttf']);
  await _loadFont('IBMPlexSansArabic', [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
  ]);
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) {
    final icons = File(
        '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) await _loadFont('MaterialIcons', [icons.path]);
  }
}

Future<void> _shoot(WidgetTester tester, String file, Widget home) async {
  SharedPreferences.setMockInitialValues({
    'lat': 30.0444,
    'lng': 31.2357,
    'tasbeeh_count': 33,
    'tasbeeh_total': 330,
  });
  tester.view.physicalSize = const Size(390 * 2, 844 * 2);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(ProviderScope(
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
      home: home,
    ),
  ));
  for (var round = 0; round < 4; round++) {
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
  }
  expect(tester.takeException(), isNull);
  await expectLater(
      find.byType(MaterialApp), matchesGoldenFile('goldens/$file'));
}

void main() {
  setUpAll(_loadFonts);

  setUp(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final channel in [
      'dexterous.com/flutter/local_notifications',
      'flutter_timezone',
      'athkar/overlay',
      'athkar/tajweed',
      'com.example.quran_adhkar_app/content_filter',
    ]) {
      messenger.setMockMethodCallHandler(MethodChannel(channel), (call) async {
        if (call.method == 'initialize') return true;
        if (call.method == 'pendingNotificationRequests') return <Object?>[];
        if (call.method == 'getStatus' || call.method == 'isRunning') return false;
        return null;
      });
    }
  });

  testWidgets('qibla, the permission prompt', (tester) async {
    await _shoot(tester, 'screens_qibla_390.png', const QiblaScreen());
  });

  testWidgets('qibla, the needle', (tester) async {
    await _shoot(
        tester,
        'screens_qibla_needle_390.png',
        const QiblaScreen(
          preview: QiblaPreview(
            stage: QiblaStage.ready,
            heading: 118,
            accuracy: CompassAccuracy.high,
            place: 'طنطا، الغربية',
          ),
        ));
  });

  testWidgets('qibla, a phone with no compass', (tester) async {
    await _shoot(
        tester,
        'screens_qibla_no_sensor_390.png',
        const QiblaScreen(preview: QiblaPreview(stage: QiblaStage.sensorMissing)));
  });

  testWidgets('tasbih', (tester) async {
    await _shoot(tester, 'screens_tasbih_390.png', const TasbeehScreen());
  });

  testWidgets('the streak', (tester) async {
    await _shoot(tester, 'screens_streak_390.png', const StreakScreen());
  });

  testWidgets('the hijri calendar', (tester) async {
    await _shoot(tester, 'screens_calendar_390.png',
        HijriCalendarScreen(initialDate: DateTime(2026, 12, 27)));
  });

  testWidgets('the adhan settings', (tester) async {
    await _shoot(
        tester, 'screens_adhan_settings_390.png', const AdhanSettingsScreen());
  });

  testWidgets('content filter', (tester) async {
    await _shoot(
        tester, 'screens_content_filter_390.png', const ContentFilterScreen());
  });
}
