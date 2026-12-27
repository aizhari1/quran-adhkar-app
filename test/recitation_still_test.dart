// شاشة التلاوة في الحالات الثلاث التي يقابلها القارئ: النموذج مش على
// التليفون، والنموذج بينزل، والنموذج جاهز. الصور بالحجم الحقيقي 390×844.
//
// Run with: flutter test --update-goldens test/recitation_still_test.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_adhkar_app/core/theme/app_theme.dart';
import 'package:quran_adhkar_app/features/recitation/data/recitation_scorer.dart';
import 'package:quran_adhkar_app/features/recitation/presentation/recitation_view.dart';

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
      home: child,
    );

void _noop() {}

void main() {
  setUpAll(_loadFonts);

  const fatiha = <String>[
    'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
    'ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَٰلَمِينَ',
    'ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
    'مَٰلِكِ يَوْمِ ٱلدِّينِ',
    'إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ',
    'ٱهْدِنَا ٱلصِّرَٰطَ ٱلْمُسْتَقِيمَ',
    'صِرَٰطَ ٱلَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ ٱلْمَغْضُوبِ عَلَيْهِمْ وَلَا ٱلضَّآلِّينَ',
  ];

  Future<void> shoot(WidgetTester tester, RecitationView view,
      String name) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(view));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    // The plate is a bundled image and the line map is loaded from an asset:
    // both are asynchronous, and a golden shot before they land is a picture of
    // an empty screen.
    await tester.runAsync(() async {
      await precacheImage(
          const AssetImage('assets/mushaf/p1.webp'),
          tester.element(find.byType(MaterialApp)));
      await Future<void>.delayed(const Duration(milliseconds: 120));
    });
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    expect(tester.takeException(), isNull);
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
  }

  testWidgets('the new recogniser, not on the phone yet', (tester) async {
    await shoot(
        tester,
        const RecitationView(
          surahName: 'الفاتحة',
          surah: 1,
          ayahs: fatiha,
          phase: RecitationPhase.absent,
          tajweed: true,
          total: 55500000,
          onDownload: _noop,
          onStart: _noop,
          onStartRecite: _noop,
        ),
        'recitation_tajweed_absent_390');
  });

  testWidgets('the new recogniser downloading', (tester) async {
    await shoot(
        tester,
        const RecitationView(
          surahName: 'الفاتحة',
          surah: 1,
          ayahs: fatiha,
          phase: RecitationPhase.downloading,
          tajweed: true,
          received: 20114500,
          total: 55500000,
          onDownload: _noop,
          onStart: _noop,
          onStartRecite: _noop,
        ),
        'recitation_tajweed_downloading_390');
  });

  testWidgets('before the model is on the phone', (tester) async {
    await shoot(
        tester,
        const RecitationView(
          surahName: 'الفاتحة',
          surah: 1,
          ayahs: fatiha,
          phase: RecitationPhase.absent,
          total: 36081762,
          onDownload: _noop,
          onStart: _noop,
          onStartRecite: _noop,
        ),
        'recitation_model_absent_390');
  });

  testWidgets('while the model downloads', (tester) async {
    await shoot(
        tester,
        const RecitationView(
          surahName: 'الفاتحة',
          surah: 1,
          ayahs: fatiha,
          phase: RecitationPhase.downloading,
          received: 12998246,
          total: 36081762,
          onDownload: _noop,
          onStart: _noop,
          onStartRecite: _noop,
        ),
        'recitation_model_downloading_390');
  });

  RecitationScore scoreOf(List<WordStatus> perAyah) {
    final words = <RecitationWord>[];
    for (var i = 0; i < fatiha.length; i++) {
      for (final w in fatiha[i].split(' ')) {
        words.add(RecitationWord(expected: w, status: perAyah[i]));
      }
    }
    return RecitationScore(words);
  }

  testWidgets('the blank page before he starts', (tester) async {
    await shoot(
        tester,
        const RecitationView(
          surahName: 'الفاتحة',
          surah: 1,
          ayahs: fatiha,
          phase: RecitationPhase.ready,
          onStart: _noop,
          onStartRecite: _noop,
        ),
        'recitation_page_blank_390');
  });

  testWidgets('mid-recitation, three ayat written back', (tester) async {
    await shoot(
        tester,
        RecitationView(
          surahName: 'الفاتحة',
          surah: 1,
          ayahs: fatiha,
          phase: RecitationPhase.ready,
          started: true,
          recording: true,
          onStart: _noop,
          onStop: _noop,
          onStartRecite: _noop,
          score: scoreOf(const [
            WordStatus.matched,
            WordStatus.matched,
            WordStatus.matched,
            WordStatus.missed,
            WordStatus.missed,
            WordStatus.missed,
            WordStatus.missed,
          ]),
        ),
        'recitation_page_mid_390');
  });

  testWidgets('the phoneme model answered, and says so', (tester) async {
    await shoot(
        tester,
        RecitationView(
          surahName: 'الفاتحة',
          surah: 1,
          ayahs: fatiha,
          phase: RecitationPhase.ready,
          started: true,
          recording: false,
          onStart: _noop,
          onStop: _noop,
          onStartRecite: _noop,
          currentAyah: 0,
          engine: 'فونيمات',
          heard: 'بِسمِللَااهِررَحمَاانِررَحِيم',
          match: const AyahMatch(matched: true, covered: 4, total: 4),
        ),
        'recitation_phoneme_heard_390');
  });

  testWidgets('one ayah heard', (tester) async {
    await shoot(
        tester,
        RecitationView(
          surahName: 'الفاتحة',
          surah: 1,
          ayahs: fatiha,
          phase: RecitationPhase.ready,
          started: true,
          onStart: _noop,
          onStop: _noop,
          onStartRecite: _noop,
          revealed: const {0, 1},
          currentAyah: 2,
          heard: 'الحمد لله رب العالمين',
          match: const AyahMatch(matched: true, covered: 5, total: 5),
        ),
        'recitation_ayah_matched_390');
  });

  testWidgets('one ayah not heard', (tester) async {
    await shoot(
        tester,
        RecitationView(
          surahName: 'الفاتحة',
          surah: 1,
          ayahs: fatiha,
          phase: RecitationPhase.ready,
          started: true,
          onStart: _noop,
          onStop: _noop,
          onStartRecite: _noop,
          revealed: const {0},
          currentAyah: 1,
          heard: 'الحمد',
          match: const AyahMatch(matched: false, covered: 1, total: 5),
        ),
        'recitation_ayah_failed_390');
  });

  testWidgets('the whole page, fully recited', (tester) async {
    await shoot(
        tester,
        RecitationView(
          surahName: 'الفاتحة',
          surah: 1,
          ayahs: fatiha,
          phase: RecitationPhase.ready,
          started: true,
          onStart: _noop,
          onStop: _noop,
          onStartRecite: _noop,
          heard: 'بسم الله الرحمن الرحيم الحمد لله رب العالمين',
          score: scoreOf(const [
            WordStatus.matched,
            WordStatus.matched,
            WordStatus.matched,
            WordStatus.matched,
            WordStatus.matched,
            WordStatus.matched,
            WordStatus.matched,
          ]),
        ),
        'recitation_page_full_390');
  });

  testWidgets('the result', (tester) async {
    await shoot(
        tester,
        RecitationView(
          surahName: 'الفاتحة',
          surah: 1,
          ayahs: fatiha,
          phase: RecitationPhase.ready,
          started: true,
          onStart: _noop,
          onStop: _noop,
          onStartRecite: _noop,
          heard: 'الحمد لله رب العالمين',
          score: scoreOf(const [
            WordStatus.matched,
            WordStatus.matched,
            WordStatus.matched,
            WordStatus.matched,
            WordStatus.missed,
            WordStatus.missed,
            WordStatus.missed,
          ]),
        ),
        'recitation_page_result_390');
  });
}
