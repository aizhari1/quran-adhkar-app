import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_adhkar_app/core/theme/app_theme.dart';
import 'package:quran_adhkar_app/features/qasas/data/qasas_repository.dart';
import 'package:quran_adhkar_app/features/qasas/presentation/qasas_screen.dart';
import 'package:quran_adhkar_app/features/qasas/presentation/qasas_anbiya_screen.dart';
import 'package:quran_adhkar_app/features/qasas/presentation/qasas_surah_screen.dart';

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    loader.addFont(Future.value(
        ByteData.view(Uint8List.fromList(File(path).readAsBytesSync()).buffer)));
  }
  await loader.load();
}

final _collection =
    parseQasasCollection(File('assets/qasas/qasas.json').readAsStringSync());

Widget _wrap(Widget child) => ProviderScope(
      overrides: [
        qasasProvider.overrideWith((ref) async => _collection),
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
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root != null) {
      final f = File(
          '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
      if (f.existsSync()) await _loadFont('MaterialIcons', [f.path]);
    }
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }
  }

  test('seven surahs named for prophets, every verse with its tafsir', () {
    expect(_collection.surahs.length, 7);
    expect(_collection.surahs.map((s) => s.number), [10, 11, 12, 14, 19, 47, 71]);
    expect(_collection.verseCount, 559);
    for (final surah in _collection.surahs) {
      expect(surah.verses.first.ayah, 1);
      expect(surah.verses.last.ayah, surah.verses.length);
      for (final verse in surah.verses) {
        expect(verse.text, isNotEmpty);
        expect(verse.tafsir, isNotEmpty,
            reason: 'every verse must carry its al-Muyassar');
      }
    }
  });

  test('the third layer carries Bukhari\'s book of the prophets', () {
    expect(_collection.hadithBookName, 'أحاديث الأنبياء');
    expect(_collection.narrations.length, 154);
    expect(_collection.narrations.first.preview.startsWith('…'), isTrue);
    expect(_collection.narrations.first.preview.startsWith('حدثنا'), isFalse);
  });

  testWidgets('the list, a surah, and the hadith layer at 390', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(const QasasScreen()));
    await settle(tester);
    expect(find.text('سورة يوسف'), findsOneWidget);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/qasas_list_390.png'));

    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.push(MaterialPageRoute<void>(
        builder: (_) => const QasasSurahScreen(number: 12)));
    await settle(tester);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/qasas_surah_390.png'));

    nav.pop();
    await settle(tester);
    nav.push(MaterialPageRoute<void>(
        builder: (_) => const QasasAnbiyaScreen()));
    await settle(tester);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/qasas_anbiya_390.png'));

    nav.push(MaterialPageRoute<void>(
        builder: (_) => QasasAnbiyaNarrationScreen(
            number: _collection.narrations[1].number)));
    await settle(tester);
    expect(find.text('السابق'), findsOneWidget);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/qasas_anbiya_narration_390.png'));
  });

  // A long verse at 360: the ayah number must stay on its first line.
  testWidgets('a long verse at 360 keeps its number beside it', (tester) async {
    tester.view.physicalSize = const Size(360 * 2, 780 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(const QasasSurahScreen(number: 12)));
    await settle(tester);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/qasas_surah_360.png'));
  });
}
