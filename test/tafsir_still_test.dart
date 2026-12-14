// Renders the mushaf page at 390 with the tafsir sheet open over it, and the
// same page again after the sheet is dismissed, so both can be inspected as
// pixels rather than trusted from a string match.
//
// Run with: flutter test --update-goldens test/tafsir_still_test.dart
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
import 'package:quran_adhkar_app/features/quran/data/tafsir_repository.dart';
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

Widget _wrap(Widget child) => ProviderScope(
      overrides: [
        mushafProvider.overrideWith((ref) async => _pages),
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
    await _loadFont('UthmanicHafs', ['assets/fonts/UthmanicHafs.ttf']);
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root != null) {
      final f = File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
      if (f.existsSync()) await _loadFont('MaterialIcons', [f.path]);
    }
    // Warm the bundled tafsir outside the fake-async pump so the sheet has real
    // text to draw rather than a spinner.
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await TafsirRepository().forAyah(2, 1, TafsirSource.muyassar);
  });

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }
  }

  double pixels(WidgetTester tester) => tester
      .state<ScrollableState>(find.byType(Scrollable).first)
      .position
      .pixels;

  testWidgets('tafsir sheet over page 2, then the page again', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(const MushafReaderScreen(initialPage: 2)));
    await settle(tester);
    expect(find.text('﴿ ٢ ﴾'), findsOneWidget);
    final before = pixels(tester);

    // The ayah block is the tallest RichText on the page.
    Rect? best;
    for (final element in find.byType(RichText).evaluate()) {
      final r = tester.getRect(find.byWidget(element.widget));
      if (best == null || r.height > best.height) best = r;
    }
    final rect = best!;
    await tester.tapAt(Offset(rect.right - 40, rect.top + 18));
    await settle(tester);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/tafsir_sheet_390.png'));

    // Dismiss by tapping the barrier above the sheet, then check the reader is
    // exactly where it was.
    await tester.tapAt(const Offset(195, 40));
    await settle(tester);
    expect(find.text('﴿ ٢ ﴾'), findsOneWidget);
    expect(pixels(tester), before,
        reason: 'closing the sheet must leave the page where it was');
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/mushaf_page2_closed_390.png'));
  });
}
