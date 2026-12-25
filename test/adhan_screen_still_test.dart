// شاشة الأذان, the two treatments, both dark, both with المغرب and the longest
// reciter name in the app, so the hard case is the one being judged.
//
// Run with: flutter test --update-goldens test/adhan_screen_still_test.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_adhkar_app/core/theme/app_theme.dart';
import 'package:quran_adhkar_app/features/adhan/presentation/adhan_screen.dart';
import 'package:quran_adhkar_app/features/adhkar/data/adhan_dua.dart';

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
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) {
    final icons =
        File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) await _loadFont('MaterialIcons', [icons.path]);
  }
}

Widget _wrap(Widget child, {bool dark = true}) => MaterialApp(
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
    );

void main() {
  setUpAll(_loadFonts);

  Future<void> shoot(WidgetTester tester, AdhanScreenStyle style, String name,
      {bool dark = true, DateTime? at}) async {
    String? dua;
    await tester.runAsync(() async {
      dua = await postAdhanDua();
    });
    expect(dua, isNotNull, reason: 'the post-adhan dua must come from the data');

    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(dark: dark,
      AdhanScreen(
        prayer: 'المغرب',
        at: at ?? DateTime(2026, 12, 19, 17, 12),
        place: 'طنطا، الغربية',
        reciter: 'عبدالباسط عبدالصمد',
        hijriDate: AdhanScreen.hijriFor(DateTime(2026, 12, 19)),
        elapsed: const Duration(seconds: 41),
        total: const Duration(minutes: 3, seconds: 12),
        dua: dua,
        style: style,
      ),
    ));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    expect(tester.takeException(), isNull);
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
  }

  testWidgets('the arch treatment', (tester) async {
    await shoot(tester, AdhanScreenStyle.mihrab, 'adhan_mihrab_390');
  });

  testWidgets('the star treatment', (tester) async {
    await shoot(tester, AdhanScreenStyle.star, 'adhan_star_390');
  });

  // A minute that must pad: 12:05. If the formatter ever stopped padding, this
  // frame would read «١٢:٥» and the crop would show one digit where there must
  // be two.
  testWidgets('a padded single-digit minute', (tester) async {
    await shoot(tester, AdhanScreenStyle.mihrab, 'adhan_mihrab_1205_390',
        at: DateTime(2026, 12, 19, 12, 5));
  });

  testWidgets('the arch treatment in the light theme', (tester) async {
    await shoot(tester, AdhanScreenStyle.mihrab, 'adhan_mihrab_light_390',
        dark: false);
  });
}
