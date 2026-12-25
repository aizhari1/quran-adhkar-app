// The sheet that comes up when an ayah is touched on the printed page.
//
// It used to show four lines of the ayah and a button that opened the tafsir in
// a second sheet. It now shows the ayah and its tafsir together, with the
// source named under it, and the share and copy actions carry both — which is
// what the screen shows: the meaning beside the words, shareable from there.
//
// Run with: flutter test --update-goldens test/ayah_tafsir_sheet_still_test.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:quran_adhkar_app/core/theme/app_colors.dart';
import 'package:quran_adhkar_app/core/theme/app_theme.dart';
import 'package:quran_adhkar_app/core/theme/islamic_background.dart';
import 'package:quran_adhkar_app/features/quran/data/tafsir_repository.dart';
import 'package:quran_adhkar_app/features/quran/mushaf/data/ayah_map.dart';
import 'package:quran_adhkar_app/features/quran/mushaf/presentation/ayah_actions_sheet.dart';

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

Widget _wrap(Widget child) => ProviderScope(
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
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('the bundled tafsir answers with no network', () async {
    final text = await TafsirRepository()
        .forAyah(2, 255, TafsirSource.muyassar);
    expect(text, isNotNull);
    expect(text!.trim(), isNotEmpty);
  });

  testWidgets('ayah and tafsir come up together', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_wrap(Scaffold(
      backgroundColor: AppColors.cardDark,
      body: AyahActionsSheet(target: const AyahRef(surah: 2, ayah: 255)),
    )));
    // The sheet shows a spinner while the bundled tafsir is read, so settling
    // would wait for an animation that never ends. Let the asset read finish in
    // real time, then draw the result.
    await tester.pump();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 600));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // The tafsir is on the sheet with the ayah, named, and the actions carry
    // it: that is the whole point of the change.
    expect(find.textContaining('التفسير الميسر'), findsWidgets);
    expect(find.text('شارك مع التفسير'), findsOneWidget);
    expect(find.text('انسخ الآية والتفسير'), findsOneWidget);

    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/ayah_tafsir_sheet_390.png'));
  });
}
