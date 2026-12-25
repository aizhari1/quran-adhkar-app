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

const _short = 'وَقُل رَّبِّ زِدْنِي عِلْمًا';
const _long =
    'وَإِذَا سَأَلَكَ عِبَادِي عَنِّي فَإِنِّي قَرِيبٌ أُجِيبُ دَعْوَةَ الدَّاعِ '
    'إِذَا دَعَانِ فَلْيَسْتَجِيبُوا لِي وَلْيُؤْمِنُوا بِي لَعَلَّهُمْ يَرْشُدُونَ';
const _longest =
    'يَا أَيُّهَا الَّذِينَ آمَنُوا إِذَا تَدَايَنتُم بِدَيْنٍ إِلَى أَجَلٍ '
    'مُّسَمًّى فَاكْتُبُوهُ وَلْيَكْتُب بَّيْنَكُمْ كَاتِبٌ بِالْعَدْلِ وَلَا '
    'يَأْبَ كَاتِبٌ أَن يَكْتُبَ كَمَا عَلَّمَهُ اللَّهُ فَلْيَكْتُبْ وَلْيُمْلِلِ '
    'الَّذِي عَلَيْهِ الْحَقُّ وَلْيَتَّقِ اللَّهَ رَبَّهُ وَلَا يَبْخَسْ مِنْهُ '
    'شَيْئًا فَإِن كَانَ الَّذِي عَلَيْهِ الْحَقُّ سَفِيهًا أَوْ ضَعِيفًا أَوْ لَا '
    'يَسْتَطِيعُ أَن يُمْلِلَ هُوَ فَلْيُمْلِلْ وَلِيُّهُ بِالْعَدْلِ '
    'وَاسْتَشْهِدُوا شَهِيدَيْنِ مِن رِّجَالِكُمْ فَإِن لَّمْ يَكُونَا رَجُلَيْنِ '
    'فَرَجُلٌ وَامْرَأَتَانِ مِمَّن تَرْضَوْنَ مِنَ الشُّهَدَاءِ';

Future<void> _shoot(WidgetTester tester, String text, String file) async {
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
          child: AyahShareCard(text: text, reference: 'البقرة ٢٨٢'),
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

  testWidgets('short ayah', (t) => _shoot(t, _short, 'share_card_short.png'));
  testWidgets('long ayah', (t) => _shoot(t, _long, 'share_card_long.png'));
  testWidgets(
      'the longest ayah in the Quran', (t) => _shoot(t, _longest, 'share_card_longest.png'));
}
