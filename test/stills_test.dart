// Renders the sections hub and the hadith section at a real phone size and
// writes them as PNGs, so a still can be inspected without a device.
//
// Run with: flutter test --update-goldens test/stills_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:quran_adhkar_app/core/theme/app_theme.dart';
import 'package:quran_adhkar_app/core/theme/app_colors.dart';
import 'package:quran_adhkar_app/core/seasonal/season.dart';
import 'package:quran_adhkar_app/core/theme/islamic_background.dart';
import 'package:quran_adhkar_app/features/hadith/data/hadith_repository.dart';
import 'package:quran_adhkar_app/features/hadith/presentation/hadith_screen.dart';
import 'package:quran_adhkar_app/features/hadith/presentation/hadith_detail_screen.dart';
import 'package:quran_adhkar_app/features/sections/presentation/sections_screen.dart';
import 'package:quran_adhkar_app/features/tasbeeh/presentation/tasbeeh_screen.dart';

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    final bytes = File(path).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(Uint8List.fromList(bytes).buffer)));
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
  await _loadFont('ScheherazadeNew', ['assets/fonts/ScheherazadeNew-Regular.ttf']);
  // Icon glyphs come from the SDK's own font. Resolve it from FLUTTER_ROOT so
  // the test does not depend on one machine's paths, and carry on without it if
  // it cannot be found rather than failing the stills.
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) {
    final icons =
        File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) {
      await _loadFont('MaterialIcons', [icons.path]);
    }
  }
}

/// The asset bundle is real file I/O, which a widget test will not run while it
/// pumps, so the collection is parsed straight from the file and injected.
final _collection = parseHadithCollection(
    File('assets/hadith/nawawi40.json').readAsStringSync());

Widget _wrap(Widget child) => ProviderScope(
      overrides: [
        hadithCollectionProvider.overrideWith((ref) async => _collection),
      ],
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
        home: child,
      ),
    );

void main() {
  setUpAll(_loadFonts);

  Future<void> shoot(
    WidgetTester tester,
    Widget screen,
    String name, {
    Size logical = const Size(390, 844),
  }) async {
    tester.view.physicalSize = Size(logical.width * 2, logical.height * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(screen));
    // A loading spinner never settles, so pump a bounded number of frames
    // instead of waiting for the tree to go quiet.
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  testWidgets('sections hub', (tester) async {
    await shoot(tester, const SectionsScreen(), 'sections_hub');
  });

  testWidgets('hadith list', (tester) async {
    await shoot(tester, const HadithScreen(), 'hadith_list');
  });

  testWidgets('hadith detail', (tester) async {
    await shoot(tester, const HadithDetailScreen(number: 1), 'hadith_detail');
  });

  // The detail screen is the one a reader judges hardest, and it carries fully
  // vocalised text, so it is also rendered at a small phone size where a line
  // has the least room and a clipped harakah would show.
  testWidgets('hadith detail on a small phone', (tester) async {
    await shoot(tester, const HadithDetailScreen(number: 1), 'hadith_detail_small',
        logical: const Size(360, 640));
  });

  testWidgets('sections in Ramadan', (tester) async {
    AppColors.setSeason(seasonFor(DateTime(2026, 2, 20))!.palette);
    await shoot(tester, const SectionsScreen(), 'sections_ramadan');
    AppColors.setSeason(null);
  });

  testWidgets('sections on Eid al-Fitr', (tester) async {
    AppColors.setSeason(seasonFor(DateTime(2026, 3, 20))!.palette);
    await shoot(tester, const SectionsScreen(), 'sections_eid');
    AppColors.setSeason(null);
  });

  testWidgets('sebha', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await shoot(tester, const TasbeehScreen(), 'sebha');
  });
}
