// The whole Sections screen as it actually is, rendered at a phone's width.
//
// The screen has no data to wait for, so the still is the real layout: the
// heading, the four groups, and every card at the size it will be tapped at.
// A stand-in for the app's floating tab bar (66 high, 12 clear of the bottom)
// is drawn underneath so the last row's clearance can be judged.
//
// Run with: flutter test --update-goldens test/sections_still_test.dart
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
import 'package:quran_adhkar_app/core/routing/app_router.dart';
import 'package:quran_adhkar_app/features/sections/presentation/sections_screen.dart';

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
    final icons = File(
        '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) await _loadFont('MaterialIcons', [icons.path]);
  }
}

void main() {
  setUpAll(_loadFonts);

  // The whole page in one frame: the phone-sized still above shows only the
  // first two groups, and the rest has to be looked at too.
  testWidgets('sections, the whole page', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390 * 2, 2500 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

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
        builder: (context, inner) => IslamicBackground(child: inner!),
        home: const Scaffold(
            backgroundColor: Colors.transparent, body: SectionsScreen()),
      ),
    ));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }

    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/sections_page_390.png'));
  });

  for (final width in [390, 360]) {
  testWidgets('sections, whole screen $width', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = Size(width * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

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
        builder: (context, inner) => IslamicBackground(child: inner!),
        home: const _ScreenWithTabBar(),
      ),
    ));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }

    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/sections_full_$width.png'));
  });
  }

  // The foot of the page: dragged to the end so the last group and the space
  // the dock keeps can be looked at. A still of the top only shows a heading
  // cut at the fold, which is scrolling, not the dock sitting on top of it.
  testWidgets('sections, dragged to the end', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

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
        builder: (context, inner) => IslamicBackground(child: inner!),
        home: const _ScreenWithTabBar(),
      ),
    ));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -4000));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/sections_bottom_390.png'));
  });
}

/// The screen inside the shell's own dock. The dock is drawn for real rather
/// than stood in for: a grey slab hid the fact that the real one paints six
/// icons and six labels, and hid whether the last row clears it.
class _ScreenWithTabBar extends StatelessWidget {
  const _ScreenWithTabBar();

  @override
  Widget build(BuildContext context) => const Scaffold(
        backgroundColor: Colors.transparent,
        body: SectionsScreen(),
        bottomNavigationBar: AppBottomNav(location: '/sections'),
      );
}
