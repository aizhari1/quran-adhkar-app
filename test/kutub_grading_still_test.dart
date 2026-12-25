// The hadith screen with the scholars' grades on it, at a phone's width.
//
// Two stills: a hadith Abu Dawud with four scholars on it, and a Bukhari
// hadith, which carries no per-hadith grade in the shipped data and must say
// so rather than show a label nobody wrote.
//
// Run with: flutter test --update-goldens test/kutub_grading_still_test.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:quran_adhkar_app/core/theme/app_theme.dart';
import 'package:quran_adhkar_app/features/kutub/data/kutub_repository.dart';
import 'package:quran_adhkar_app/core/theme/islamic_background.dart';
import 'package:quran_adhkar_app/features/kutub/presentation/kutub_hadith_screen.dart';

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

Future<void> _shoot(
  WidgetTester tester, {
  required String book,
  required String number,
  required String file,
}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = const Size(390 * 2, 844 * 2);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  // Bukhari is 8.8 MB of JSON: parse it before the first frame so the still
  // is the loaded book rather than a spinner.
  final container = ProviderContainer();
  addTearDown(container.dispose);
  await tester.runAsync(() async {
    await container.read(kutubBookProvider(book).future);
  });

  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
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
      home: KutubHadithScreen(book: book, number: number),
    ),
  ));
  // The book and the grading table are both bundled files read in real I/O,
  // and the grades arrive through a FutureBuilder that only resolves after the
  // screen is already built: wait for both before the shutter.
  for (var round = 0; round < 4; round++) {
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 1200));
    });
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }
  expect(tester.takeException(), isNull);
  await expectLater(
      find.byType(MaterialApp), matchesGoldenFile('goldens/$file'));

  // A long hadith pushes the previous/next row below the fold: shoot the foot
  // of the screen too, so the still shows the reader can move on.
  await tester.drag(
      find.byType(SingleChildScrollView), const Offset(0, -700));
  await tester.pump(const Duration(milliseconds: 300));
  await expectLater(find.byType(MaterialApp),
      matchesGoldenFile('goldens/${file.replaceAll('.png', '')}_bottom.png'));
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('Abu Dawud, four scholars', (tester) async {
    await _shoot(tester,
        book: 'abudawud', number: '1', file: 'kutub_grading_abudawud_390.png');
  });

  testWidgets('Bukhari, no per-hadith grade', (tester) async {
    await _shoot(tester,
        book: 'bukhari', number: '1', file: 'kutub_grading_bukhari_390.png');
  });
}
