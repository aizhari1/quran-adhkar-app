// Finishing one dhikr brings the next one up, and the still shows where the
// list ends up: the finished card behind, the next card at the top.
//
// Run with: flutter test --update-goldens test/adhkar_advance_still_test.dart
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
import 'package:quran_adhkar_app/features/adhkar/presentation/adhkar_screen.dart';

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

  testWidgets('finishing a dhikr scrolls to the next one', (tester) async {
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
        home: const AdhkarScreen(),
      ),
    ));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 900));
    });
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }

    // Open the first set.
    await tester.tap(find.byType(ListTile).first);
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    expect(find.byType(AdhkarSectionPage), findsOneWidget);

    final list = find.byType(ListView);
    final before = tester.widget<ListView>(list).controller!.offset;

    // Tap the first dhikr until its count reaches its target.
    for (var i = 0; i < 12; i++) {
      if (find.byIcon(Icons.check_circle).evaluate().isNotEmpty) break;
      await tester.tap(find.byType(Card).first);
      await tester.pump(const Duration(milliseconds: 40));
    }
    expect(find.byIcon(Icons.check_circle), findsWidgets,
        reason: 'the first dhikr should have reached its target');

    // The advance is an animation, not a jump.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 300));

    final after = tester.widget<ListView>(list).controller!.offset;
    expect(after, greaterThan(before),
        reason: 'finishing a dhikr should carry the list to the next one');

    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/adhkar_advance_390.png'));
  });
}
