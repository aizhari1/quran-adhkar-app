// «سمّع لنفسك» at a phone's width: the page covered before he starts, and the
// first ayah uncovered after he checks himself.
//
// Run with: flutter test --update-goldens test/self_recite_still_test.dart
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
import 'package:quran_adhkar_app/features/recitation/presentation/self_recite_screen.dart';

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

Future<void> _shoot(WidgetTester tester, String file,
    {bool uncover = false}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = const Size(390 * 2, 844 * 2);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(const ProviderScope(
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      home: SizedBox(),
    ),
  ));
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
      home: SelfReciteScreen(
          surah: 1,
          surahName: 'الفاتحة',
          initiallyStarted: uncover,
          initiallyShown: uncover ? 1 : 0),
    ),
  ));
  for (var round = 0; round < 4; round++) {
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
  }
  if (uncover) {
    // «اكشف الآية» uncovers the next ayah.
    final uncover = find.text('اكشف الآية');
    final start = find.textContaining('ابدأ');
    if (start.evaluate().isNotEmpty) {
      await tester.tap(start.first);
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
    }
    if (uncover.evaluate().isNotEmpty) {
      await tester.tap(uncover.first);
      // The page loads its ayat in real I/O, so the uncovered frame needs the
      // same wait as the first one.
      for (var round = 0; round < 10; round++) {
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 500));
        });
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 150));
        }
      }
    }
  }
  expect(tester.takeException(), isNull);
  await expectLater(
      find.byType(MaterialApp), matchesGoldenFile('goldens/$file'));
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('covered, before he starts', (tester) async {
    await _shoot(tester, 'self_recite_covered_390.png');
  });

  testWidgets('one ayah uncovered', (tester) async {
    await _shoot(tester, 'self_recite_uncovered_390.png', uncover: true);
  });
}
