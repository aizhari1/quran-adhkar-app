// The scheduled-notifications screen at a phone's width: reminders that are
// armed, one that reads on with nothing armed, and one that is off.
//
// Run with: flutter test --update-goldens test/reminders_schedule_still_test.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:quran_adhkar_app/core/notifications/notification_service.dart';
import 'package:quran_adhkar_app/core/theme/app_theme.dart';
import 'package:quran_adhkar_app/core/theme/islamic_background.dart';
import 'package:quran_adhkar_app/features/settings/presentation/reminders_schedule_screen.dart';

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
    final icons = File(
        '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) await _loadFont('MaterialIcons', [icons.path]);
  }
}

/// What a phone looks like when the reminders are healthy, and when one of
/// them has lost its alarm.
Future<(bool, List<ScheduledReminder>)> _fixed() async {
  final now = DateTime.now();
  final morning = DateTime(now.year, now.month, now.day, 6, 30);
  final salawat = DateTime(now.year, now.month, now.day, 14, 15);
  final voice = DateTime(now.year, now.month, now.day + 1, 9);
  return (
    true,
    [
      ScheduledReminder(
          title: 'أذكار الصباح', enabled: true, alarms: 14, next: morning),
      ScheduledReminder(
          title: 'أذكار المساء', enabled: true, alarms: 14, next: morning),
      ScheduledReminder(
          title: 'الصلاة على النبي كل ربع ساعة',
          enabled: true,
          alarms: 0,
          next: salawat,
          note: 'بتتخطى ساعات الهدوء'),
      ScheduledReminder(
          title: 'أذكار صوتية',
          enabled: true,
          alarms: 35,
          next: voice,
          note: 'من ٩ ص إلى ٩ م، كل ٣ ساعات'),
      const ScheduledReminder(
          title: 'الورد اليومي', enabled: false, alarms: 0),
    ],
  );
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('every reminder, its next fire, and whether the phone holds it',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(MaterialApp(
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
      home: RemindersScheduleScreen(loader: _fixed),
    ));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/reminders_schedule_390.png'));
  });
}
