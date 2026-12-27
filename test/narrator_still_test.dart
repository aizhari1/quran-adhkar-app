// The narrator screen at a phone's width: a chain's short name resolved to its
// entry in تقريب التهذيب, and a name the book has no entry for.
//
// Run with: flutter test --update-goldens test/narrator_still_test.dart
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
import 'package:quran_adhkar_app/features/kutub/data/taqrib_book.dart';
import 'package:quran_adhkar_app/features/kutub/presentation/narrator_screen.dart';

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
  required String name,
  required String file,
}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = const Size(390 * 2, 844 * 2);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  // The book is a bundled, gzipped file read in real I/O: load it before the
  // first frame so the still is the entry rather than a spinner.
  final container = ProviderContainer();
  addTearDown(container.dispose);
  await tester.runAsync(() async {
    await container.read(taqribBookProvider.future);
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
      home: NarratorScreen(name: name),
    ),
  ));
  for (var round = 0; round < 3; round++) {
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 600));
    });
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }
  expect(tester.takeException(), isNull);
  await expectLater(
      find.byType(MaterialApp), matchesGoldenFile('goldens/$file'));
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('قتادة, from a chain', (tester) async {
    await _shoot(tester, name: 'قتادة', file: 'narrator_qatada_390.png');
  });

  testWidgets('a name the book has no entry for', (tester) async {
    await _shoot(tester, name: 'فلان الفلاني', file: 'narrator_absent_390.png');
  });
}
