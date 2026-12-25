// Editing a prayer's record in place.
//
// The rule he set: a prayer he has already marked must be editable, not
// something he has to remove and put back. These tests hold the two halves of
// that: the store writes one prayer without touching the other four and folds
// the old key in, and the sheet returns the state he picked.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:quran_adhkar_app/core/theme/app_theme.dart';
import 'package:quran_adhkar_app/core/theme/islamic_background.dart';
import 'package:quran_adhkar_app/features/prayer_times/data/prayed_store.dart';
import 'package:quran_adhkar_app/features/prayer_times/presentation/prayer_mark_sheet.dart';

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    loader.addFont(Future.value(
        ByteData.view(Uint8List.fromList(File(path).readAsBytesSync()).buffer)));
  }
  await loader.load();
}

Future<void> _loadFonts() async {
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

  final day = DateTime(2026, 12, 25);

  test('editing one prayer leaves the other four alone', () async {
    SharedPreferences.setMockInitialValues({});
    const store = PrayedStore();
    await store.set(day, 'fajr', true);
    await store.set(day, 'dhuhr', true);
    expect(await store.read(day), {'fajr', 'dhuhr'});

    // The edit: one prayer changes state, the rest keep theirs.
    await store.set(day, 'fajr', false);
    expect(await store.read(day), {'dhuhr'});
    await store.set(day, 'fajr', true);
    expect(await store.read(day), {'fajr', 'dhuhr'});
  });

  test('the old prayer-screen key is folded in, not lost', () async {
    SharedPreferences.setMockInitialValues({
      'prayer_done_2026-12-25': <String>['asr'],
      'prayed_2026-12-25': <String>['fajr'],
    });
    const store = PrayedStore();
    expect(await store.read(day), {'fajr', 'asr'});
    // Migrated: the legacy key is gone, so a later removal sticks.
    await store.set(day, 'asr', false);
    expect(await store.read(day), {'fajr'});
  });

  test('a day keeps its own record', () async {
    SharedPreferences.setMockInitialValues({});
    const store = PrayedStore();
    await store.set(day, 'isha', true);
    expect(await store.read(day), {'isha'});
    expect(await store.read(DateTime(2026, 12, 26)), isEmpty);
  });

  testWidgets('the sheet returns the state he picked', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    bool? answer;
    await tester.pumpWidget(_wrap(Builder(
      builder: (context) => Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(
          child: TextButton(
            onPressed: () async {
              answer = await showPrayerMarkSheet(
                context,
                name: 'الفجر',
                time: DateTime(2026, 12, 25, 5, 12),
                prayed: true,
                timeZone: 'Africa/Cairo',
              );
            },
            child: const Text('افتح'),
          ),
        ),
      ),
    )));
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
    expect(find.text('مسجّلة إنك صلّيتها'), findsOneWidget);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/prayer_mark_sheet_390.png'));

    await tester.tap(find.text('مش صلّيتها'));
    await tester.pumpAndSettle();
    expect(answer, isFalse);
  });
}
