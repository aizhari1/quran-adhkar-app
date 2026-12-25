// The share card, at three lengths of ayah: a short one, a long one, and the
// longest ayah in the Quran (2:282). The card must size itself to the text —
// he saw the last line of a long ayah cut off by the card's edge — and it must
// carry the app's own mark instead of a star.
//
// Run with: flutter test --update-goldens test/ayah_share_card_still_test.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_adhkar_app/core/theme/app_theme.dart';
import 'package:quran_adhkar_app/features/quran/data/share_ayah.dart';
import 'package:quran_adhkar_app/features/quran/presentation/ayah_image_screen.dart';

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
}

const _taHa114 =
    ShareAyah(surah: 20, ayah: 114, text: 'وَقُل رَّبِّ زِدْنِي عِلْمًا');
const _baqarah186 = ShareAyah(
    surah: 2,
    ayah: 186,
    text:
    'وَإِذَا سَأَلَكَ عِبَادِي عَنِّي فَإِنِّي قَرِيبٌ أُجِيبُ دَعْوَةَ الدَّاعِ '
    'إِذَا دَعَانِ فَلْيَسْتَجِيبُوا لِي وَلْيُؤْمِنُوا بِي لَعَلَّهُمْ يَرْشُدُونَ');
const _baqarah282 = ShareAyah(
    surah: 2,
    ayah: 282,
    text:
    'يَا أَيُّهَا الَّذِينَ آمَنُوا إِذَا تَدَايَنتُم بِدَيْنٍ إِلَى أَجَلٍ '
    'مُّسَمًّى فَاكْتُبُوهُ وَلْيَكْتُب بَّيْنَكُمْ كَاتِبٌ بِالْعَدْلِ وَلَا '
    'يَأْبَ كَاتِبٌ أَن يَكْتُبَ كَمَا عَلَّمَهُ اللَّهُ فَلْيَكْتُبْ وَلْيُمْلِلِ '
    'الَّذِي عَلَيْهِ الْحَقُّ وَلْيَتَّقِ اللَّهَ رَبَّهُ وَلَا يَبْخَسْ مِنْهُ '
    'شَيْئًا فَإِن كَانَ الَّذِي عَلَيْهِ الْحَقُّ سَفِيهًا أَوْ ضَعِيفًا أَوْ لَا '
    'يَسْتَطِيعُ أَن يُمْلِلَ هُوَ فَلْيُمْلِلْ وَلِيُّهُ بِالْعَدْلِ '
    'وَاسْتَشْهِدُوا شَهِيدَيْنِ مِن رِّجَالِكُمْ فَإِن لَّمْ يَكُونَا رَجُلَيْنِ '
    'فَرَجُلٌ وَامْرَأَتَانِ مِمَّن تَرْضَوْنَ مِنَ الشُّهَدَاءِ');

Future<void> _shoot(WidgetTester tester, ShareAyah ayah, String file) async {
  tester.view.physicalSize = const Size(360 * 2, 1200 * 2);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark,
    home: Scaffold(
      backgroundColor: const Color(0xFF15170F),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: AyahShareCard(ayah: ayah),
        ),
      ),
    ),
  ));
  // The wordmark is an asset image and decodes off the test's fake clock: give
  // it real time before the shutter, or the card is shot without its mark.
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
  });
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
  expect(tester.takeException(), isNull);
  await expectLater(
      find.byType(MaterialApp), matchesGoldenFile('goldens/$file'));
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('short ayah, Ta-Ha 114',
      (t) => _shoot(t, _taHa114, 'share_card_short.png'));
  testWidgets('long ayah, Al-Baqarah 186',
      (t) => _shoot(t, _baqarah186, 'share_card_long.png'));
  testWidgets('the longest ayah in the Quran, Al-Baqarah 282',
      (t) => _shoot(t, _baqarah282, 'share_card_longest.png'));

  test('the citation comes from the same numbers as the text', () {
    expect(_taHa114.reference, 'طه ١١٤');
    expect(_baqarah186.reference, 'البقرة ١٨٦');
    expect(_baqarah282.reference, 'البقرة ٢٨٢');
  });
}
