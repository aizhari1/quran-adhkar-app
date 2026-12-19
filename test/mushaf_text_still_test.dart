// The text reader at 390, dark and light, so the two things he called a mess
// are checked as pixels: no name said twice, and the page is paper in both
// themes rather than an inverted night page.
//
// Run with: flutter test --update-goldens test/mushaf_text_still_test.dart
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
import 'package:quran_adhkar_app/features/quran/mushaf/presentation/mushaf_reader_screen.dart';

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    loader.addFont(Future.value(
        ByteData.view(Uint8List.fromList(File(path).readAsBytesSync()).buffer)));
  }
  await loader.load();
}

final _pages = jsonDecode(File('assets/quran/quran.json').readAsStringSync())
    as List<dynamic>;

Widget _wrap(Widget child, {required bool dark}) => ProviderScope(
      overrides: [
        mushafProvider.overrideWith((ref) async => _pages),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: dark ? AppTheme.dark : AppTheme.light,
        locale: const Locale('ar'),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('ar')],
        home: child,
      ),
    );

void main() {
  setUpAll(() async {
    await _loadFont('Amiri', ['assets/fonts/Amiri-Regular.ttf']);
    await _loadFont('IBMPlexSansArabic', [
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Medium.ttf',
      'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
    ]);
    await _loadFont('ScheherazadeNew', ['assets/fonts/ScheherazadeNew-Regular.ttf']);
    await _loadFont('UthmanicHafs', ['assets/fonts/UthmanicHafs.ttf']);
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root != null) {
      final icons = File(
          '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
      if (icons.existsSync()) await _loadFont('MaterialIcons', [icons.path]);
    }
  });

  Future<void> shoot(WidgetTester tester, String name, {required bool dark}) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(
        const MushafReaderScreen(initialPage: 2), dark: dark));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    expect(tester.takeException(), isNull);
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
  }

  testWidgets('the text reader in the dark theme', (tester) async {
    await shoot(tester, 'mushaf_text_dark_390', dark: true);
  });

  testWidgets('the text reader in the light theme', (tester) async {
    await shoot(tester, 'mushaf_text_light_390', dark: false);
  });
}
