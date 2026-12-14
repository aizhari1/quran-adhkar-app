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
  });

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }
  }

  testWidgets('a horizontal swipe turns the page', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(const MushafReaderScreen(initialPage: 1)));
    await settle(tester);
    expect(find.text('﴿ ١ ﴾'), findsOneWidget);

    // RTL: the next page lies to the left, so the finger travels right to left.
    final pv = tester.widget<PageView>(find.byType(PageView));
    print('physics: ${pv.physics}');
    print('scrollDirection: ${pv.scrollDirection}');
    final pos = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    print('before: pixels=${pos.pixels} max=${pos.maxScrollExtent}');
    await tester.timedDrag(find.byType(PageView), const Offset(-300, 0),
        const Duration(milliseconds: 250));
    await settle(tester);
    final pos2 = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    print('after: pixels=${pos2.pixels}');
    for (final t in tester.widgetList<Text>(find.byType(Text))) {
      final d = t.data ?? '';
      if (d.contains('﴿')) print('label: $d');
    }
    expect(find.text('﴿ ٢ ﴾'), findsOneWidget,
        reason: 'a swipe should turn the mushaf page');

    final posR = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    print('after forward: pixels=${posR.pixels}');
    await tester.timedDrag(find.byType(PageView), const Offset(300, 0),
        const Duration(milliseconds: 250));
    await settle(tester);
    final posR2 = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    print('after back: pixels=${posR2.pixels}');
    for (final t in tester.widgetList<Text>(find.byType(Text))) {
      final d = t.data ?? '';
      if (d.contains('﴿')) print('label2: $d');
    }
    expect(find.text('﴿ ١ ﴾'), findsOneWidget,
        reason: 'a swipe back should return to the previous page');
  });

  testWidgets('tapping an ayah opens its tafsir over the page', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(const MushafReaderScreen(initialPage: 2)));
    await settle(tester);
    final blocks = find.byType(RichText);
    print('richtext count: ${blocks.evaluate().length}');
    for (var i = 0; i < blocks.evaluate().length; i++) {
      print('  [$i] ${tester.getRect(blocks.at(i))}');
    }
    // The ayah block is the tallest RichText on the page; the small ones are
    // the rosettes.
    Rect? best;
    for (var i = 0; i < blocks.evaluate().length; i++) {
      final r = tester.getRect(blocks.at(i));
      if (best == null || r.height > best.height) best = r;
    }
    final rect = best!;
    await tester.tapAt(Offset(rect.right - 40, rect.top + 18));
    await settle(tester);
    final headers = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .where((d) => d.contains('·'))
        .toList();
    print('sheet headers: $headers');
    expect(headers.any((h) => h.contains('البقرة')), isTrue,
        reason: 'the sheet should name the surah');
  });

  testWidgets('top bar at 360', (tester) async {
    tester.view.physicalSize = const Size(360 * 2, 780 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(const MushafReaderScreen(initialPage: 1)));
    await settle(tester);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/mushaf_360.png'));
  });

  // A long surah name is what squeezes the top row, so page 2 (Al-Baqarah) is
  // rendered at the narrow width as well.
  testWidgets('top bar at 360 with a long surah name', (tester) async {
    tester.view.physicalSize = const Size(360 * 2, 780 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(const MushafReaderScreen(initialPage: 2)));
    await settle(tester);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/mushaf_360_page2.png'));
  });

  testWidgets('top bar at 390', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(const MushafReaderScreen(initialPage: 1)));
    await settle(tester);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/mushaf_390.png'));
  });
}
