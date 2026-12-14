// The shared ayah card: the tafsir is fitted by size, and dropped rather than
// cut. Three stills show the same ayah with a short tafsir, a long one at the
// floor, and one too long to show at all.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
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
  await _loadFont('IBMPlexSansArabic', [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
  ]);
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) {
    final icons =
        File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) await _loadFont('MaterialIcons', [icons.path]);
  }
}

final _verses = (jsonDecode(File('assets/qasas/qasas.json').readAsStringSync())
        as Map<String, dynamic>)['surahs'][0]['verses'] as List<dynamic>;

String _tafsirAt(int i) => _verses[i]['tafsir'] as String;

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
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ),
      ),
    );

void main() {
  setUpAll(_loadFonts);

  test('a tafsir that cannot fit at the floor is dropped, not cut', () {
    const width = 334.0;
    const height = 400.0;
    expect(AyahShareCard.tafsirSizeFor('قصير', width, height),
        AyahShareCard.tafsirSizes.first);
    expect(AyahShareCard.tafsirSizeFor('طويل ' * 400, width, 20), isNull);
  });

  Future<void> shoot(WidgetTester tester, String? tafsir, String name) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(AyahShareCard(
      text: _verses[0]['text'] as String,
      reference: 'يونس ١',
      tafsir: tafsir,
    )));
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.takeException(), isNull,
        reason: 'the card must not overflow: $name');
    await expectLater(
        find.byType(AyahShareCard), matchesGoldenFile('goldens/$name.png'));
  }

  testWidgets('tafsir at full size', (tester) async {
    await shoot(tester, _tafsirAt(0), 'ayah_card_full_390');
  });

  /// The room the card leaves for the tafsir, computed the same way the card
  /// computes it, so the still lands on the smallest allowed size.
  double _room(double cardWidth, double cardHeight) {
    final width = cardWidth - 56;
    double h(String v, TextStyle st) {
      final p = TextPainter(
        text: TextSpan(text: v, style: st),
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.center,
      )..layout(maxWidth: width);
      return p.height;
    }

    return cardHeight -
        40 -
        26 -
        h(_verses[0]['text'] as String, AyahShareCard.ayahStyle) -
        14 -
        1 -
        12 -
        h('يونس ١', const TextStyle(fontFamily: 'IBMPlexSansArabic', fontSize: 12)) -
        14 -
        12 -
        (14 + 4 + 16);
  }

  String _atFloor() {
    final full = '${_tafsirAt(1)} ${_tafsirAt(2)}';
    final room = _room(358, 358 * 5 / 4);
    String best = '';
    for (var n = 20; n <= full.length; n += 5) {
      final candidate = full.substring(0, n);
      if (AyahShareCard.tafsirSizeFor(candidate, 302, room) ==
          AyahShareCard.tafsirFloor) {
        best = candidate;
      }
    }
    return best;
  }

  testWidgets('tafsir at the floor', (tester) async {
    await shoot(tester, _atFloor(), 'ayah_card_floor_390');
  });

  testWidgets('tafsir dropped', (tester) async {
    await shoot(tester, List.generate(12, _tafsirAt).join(' '),
        'ayah_card_dropped_390');
  });
}
