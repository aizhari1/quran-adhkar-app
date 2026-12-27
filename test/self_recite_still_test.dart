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
import 'package:quran_adhkar_app/features/recitation/presentation/mushaf_recite_page.dart';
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
  // The page reads the mushaf in real I/O, so every step waits for it rather
  // than assuming it is already there: a still taken before the ayat arrive
  // shows a spinner, and a spinner is not a still of a screen.
  Future<void> settle() async {
    for (var round = 0; round < 10; round++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 500));
      });
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
    }
  }

  if (uncover) {
    // Does the bundle itself answer in this test? If this prints a length, the
    // asset read works and the screen is the thing not rebuilding.
    final probe = await tester.runAsync(
        () => rootBundle.loadString('assets/quran/quran.json'));
    // ignore: avoid_print
    print('PROBE bundle_len=${probe?.length}');
    await settle();
    final start = find.textContaining('ابدأ');
    if (start.evaluate().isNotEmpty) {
      await tester.tap(start.first);
      await settle();
    }
    final reveal = find.text('اكشف الآية');
    if (reveal.evaluate().isNotEmpty) {
      await tester.tap(reveal.first);
      await settle();
    }
  }
  expect(tester.takeException(), isNull);
  // A still of a spinner is not a still of a screen: say what was on it.
  // ignore: avoid_print
  final texts = find.byType(Text).evaluate()
      .map((e) => (e.widget as Text).data ?? '')
      .where((s) => s.trim().isNotEmpty)
      .take(8)
      .toList();
  // ignore: avoid_print
  print('$file: texts=$texts');
  print('$file: spinner=${find.byType(CircularProgressIndicator).evaluate().length} '
      'uncover=${find.text('اكشف الآية').evaluate().length} '
      'start=${find.text('ابدأ التلاوة').evaluate().length}');
  await expectLater(
      find.byType(MaterialApp), matchesGoldenFile('goldens/$file'));
}

const _noop = _noopFn;

void _noopFn() {}

void main() {
  setUpAll(_loadFonts);

  testWidgets('covered, before he starts', (tester) async {
    await _shoot(tester, 'self_recite_covered_390.png');
  });

  testWidgets('one ayah uncovered', (tester) async {
    await _shoot(tester, 'self_recite_uncovered_390.png', uncover: true);
  });

  // The page itself, with the ayah he is on uncovered and the rest still
  // covered: this is the frame that matters, without the screen's own loading.
  testWidgets('the page with the first ayah uncovered', (tester) async {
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
      home: Scaffold(
        appBar: AppBar(title: const Text('الفاتحة')),
        body: MushafRecitePage(
          page: 1,
          surah: 1,
          ayahs: const [
            'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
            'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ',
            'الرَّحْمَٰنِ الرَّحِيمِ',
            'مَالِكِ يَوْمِ الدِّينِ',
            'إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ',
            'اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ',
            'صِرَاطَ الَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ الْمَغْضُوبِ عَلَيْهِمْ وَلَا الضَّالِّينَ',
          ],
          revealed: const {0},
          cover: true,
          started: true,
          onStart: _noop,
        ),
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
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/self_recite_page_uncovered_390.png'));
  });
}
