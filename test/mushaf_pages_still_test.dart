// Page ٥٨٦ of the printed Madinah mushaf at phone width, and a swipe to prove
// the pages turn.
//
// Run with: flutter test --update-goldens test/mushaf_pages_still_test.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:quran_adhkar_app/core/theme/app_theme.dart';
import 'package:quran_adhkar_app/core/widgets/back_text_button.dart';
import 'package:quran_adhkar_app/features/quran/mushaf/presentation/mushaf_pages_screen.dart';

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
  // The page title is set in Amiri like the other screen heads; without it the
  // still paints the title as empty boxes.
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

void main() {
  setUpAll(_loadFonts);

  for (final page in [1, 2, 4]) {
    testWidgets('page $page at phone size', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(780, 1688);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ProviderScope(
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
          home: MushafPagesScreen(initialPage: page),
        ),
      ));
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 700));
      });
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(tester.takeException(), isNull);
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/mushaf_page_${page}_phone.png'));
    });
  }

  testWidgets('page ٥٨٦ and a page turn', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(ProviderScope(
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
        home: const MushafPagesScreen(initialPage: 586),
      ),
    ));
    // The page is an asset image: real file I/O.
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 700));
    });
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/mushaf_page_586.png'));

    // A drag rather than a fling: the page turn has to be settled before the
    // title can be read, and a fling's momentum under the test clock never
    // reaches its end.
    // The page turns to the right, the way an Arabic page is turned: the
    // reader drags the sheet from the left towards the right.
    await tester.drag(find.byType(PageView), const Offset(340, 0));
    await tester.pump();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.textContaining('٥٨٧'), findsWidgets,
        reason: 'the swipe should have moved to the next page');
  });

  testWidgets('page ٥٨٦ in the dark theme', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: const Locale('ar'),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('ar')],
        home: const MushafPagesScreen(initialPage: 586),
      ),
    ));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 700));
    });
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/mushaf_page_586_dark.png'));
  });

  testWidgets('page ٥ fills the frame', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(ProviderScope(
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
        home: const MushafPagesScreen(initialPage: 5),
      ),
    ));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 700));
    });
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/mushaf_page_5.png'));
  });

  testWidgets('the reading state: the bar gives its height to the page',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(ProviderScope(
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
        home: const MushafPagesScreen(initialPage: 5),
      ),
    ));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 700));
    });
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    final before = tester.getTopLeft(find.byType(PageView)).dy;

    // The bar used to collapse to nothing on an upward fling, leaving a reading
    // page with no title and no way back. It stays now: the fling must not move
    // the page up under a bar that is gone.
    expect(find.textContaining('صفحة'), findsWidgets,
        reason: 'the bar carries the page number');
    expect(find.byType(BackTextButton), findsOneWidget,
        reason: 'the bar carries the way back');
    await tester.fling(find.byType(PageView), const Offset(0, -280), 1400);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    final after = tester.getTopLeft(find.byType(PageView)).dy;
    expect(after, before,
        reason: 'the bar keeps its place, so the page does not move up');

    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/mushaf_page_5_reading.png'));
  });
}
