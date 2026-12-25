// القراء: the four recitations, their surah lists, and the addresses they play.
//
// Run the stills with: flutter test --update-goldens test/reciters_test.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_adhkar_app/core/theme/app_theme.dart';
import 'package:quran_adhkar_app/core/theme/islamic_background.dart';
import 'package:quran_adhkar_app/features/quran/data/surah_metadata.dart';
import 'package:quran_adhkar_app/features/quran/reciters/data/surah_reciters.dart';
import 'package:quran_adhkar_app/features/quran/reciters/presentation/reciter_surahs_screen.dart';
import 'package:quran_adhkar_app/features/quran/reciters/presentation/reciters_screen.dart';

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
  await _loadFont('ScheherazadeNew', ['assets/fonts/ScheherazadeNew-Regular.ttf']);
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) {
    final icons =
        File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) await _loadFont('MaterialIcons', [icons.path]);
  }
}

Widget _wrap(Widget child) => MaterialApp(
      theme: AppTheme.light,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, inner) => IslamicBackground(child: inner!),
      home: child,
    );

void main() {
  setUpAll(_loadFonts);

  test('the four recitations, each a whole mushaf over https', () {
    expect([for (final r in kSurahReciters) r.name], [
      'محمد صديق المنشاوي',
      'محمود خليل الحصري',
      'محمود علي البنا',
      'عبد الباسط عبد الصمد',
    ]);
    for (final reciter in kSurahReciters) {
      expect(reciter.server, startsWith('https://cdn.mp3quran.net/audio/'),
          reason: '${reciter.name} must stream over https');
      for (var n = 1; n <= 114; n++) {
        final uri = reciter.surah(n);
        expect(uri.scheme, 'https');
        expect(uri.toString(), endsWith('/${n.toString().padLeft(3, '0')}.mp3'));
        expect(surahByNumber(n).nameArabic, isNotEmpty);
      }
      expect(reciter.surah(1).toString(), endsWith('/001.mp3'));
      expect(reciter.surah(114).toString(), endsWith('/114.mp3'));
    }
    // The user cannot get البنا anywhere else in the app, so the address is checked
    // against the reciter's own directory, not a shared one.
    final banna = surahReciterById('banna');
    expect(banna, isNotNull);
    expect(banna!.server, contains('mahmoud-banna'));
  });

  testWidgets('the reciters screen', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(const RecitersScreen()));
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('محمود علي البنا'), findsOneWidget);
    expect(find.text('رجوع'), findsOneWidget);
    // No download exists, so the screen must not offer one.
    expect(find.textContaining('إلا إن طلبت'), findsNothing);
    expect(find.text('عبد الباسط عبد الصمد'), findsOneWidget);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/reciters_390.png'));
  });

  testWidgets('البنا: the surah list', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
        _wrap(const ReciterSurahsScreen(reciterId: 'banna')));
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('الفاتحة'), findsOneWidget);
    expect(find.text('البقرة'), findsOneWidget);
    expect(find.text('رجوع'), findsOneWidget);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/reciter_surahs_banna_390.png'));
  });
}
