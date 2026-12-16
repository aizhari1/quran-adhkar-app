// الاستغفار والذكر: the words, the count, and the ring.
//
// Run the stills with: flutter test --update-goldens test/dhikr_test.dart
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
import 'package:quran_adhkar_app/core/widgets/gap_ring.dart';
import 'package:quran_adhkar_app/features/dhikr/data/dhikr_repository.dart';
import 'package:quran_adhkar_app/features/dhikr/presentation/dhikr_screen.dart';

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

final _entries = parseDhikr(File(kDhikrAsset).readAsStringSync());

Widget _wrap(Widget child) => ProviderScope(
      overrides: [
        dhikrEntriesProvider.overrideWith((ref) async => _entries),
      ],
      child: MaterialApp(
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
      ),
    );

void main() {
  setUpAll(_loadFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('every dhikr is a phrase in the collection it names', () {
    expect([for (final e in _entries) e.id],
        ['istighfar-100', 'istighfar-kabeer', 'sayyid-alistighfar', 'tasbih-100']);
    for (final entry in _entries) {
      final book = File('assets/hadith/books/${entry.book}.json').readAsStringSync();
      expect(book.contains(entry.text.trim()), isTrue,
          reason: '${entry.id} is not in ${entry.bookName}');
      expect(entry.target, greaterThan(0));
      // The number is the narration's, not the app's.
      if (entry.id == 'istighfar-100' || entry.id == 'tasbih-100') {
        expect(entry.target, 100);
      }
    }
  });

  testWidgets('a tap counts, and the count survives a new screen',
      (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(const DhikrScreen()));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('أستغفر الله'), findsOneWidget);
    expect(find.text('من ١٠٠'), findsOneWidget);

    await tester.tap(find.byType(GapRing));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('١'), findsOneWidget);

    // A fresh screen reads the same store: the count is not in memory only.
    await tester.pumpWidget(_wrap(const SizedBox()));
    await tester.pumpWidget(_wrap(const DhikrScreen()));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('١'), findsOneWidget);
  });

  testWidgets('the counter screen', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(const DhikrScreen()));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    // Count a few so the ring shows the break and the fill.
    for (var i = 0; i < 6; i++) {
      await tester.tap(find.byType(GapRing));
      for (var f = 0; f < 8; f++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/dhikr_390.png'));
  });
}
