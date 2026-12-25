// The audio library and the bar it now sits in, at a phone's width, so the six
// items can be judged for crowding and the grid for its spacing before anything
// is said about them.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_adhkar_app/core/routing/app_router.dart';
import 'package:quran_adhkar_app/core/theme/app_colors.dart';
import 'package:quran_adhkar_app/core/theme/app_icons.dart';
import 'package:quran_adhkar_app/core/theme/app_theme.dart';
import 'package:quran_adhkar_app/core/theme/islamic_background.dart';
import 'package:quran_adhkar_app/features/audio/data/audio_library.dart';
import 'package:quran_adhkar_app/features/audio/data/reciter_photos.dart';
import 'package:quran_adhkar_app/features/audio/presentation/audio_library_screen.dart';
import 'package:quran_adhkar_app/features/audio/presentation/reciter_shelf.dart';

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
  await _loadFont('ScheherazadeNew', ['assets/fonts/ScheherazadeNew-Regular.ttf']);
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

const _sample = '''
{"reciters":[
 {"id":118,"name":"محمود خليل الحصري","moshaf":[
   {"id":6,"name":"حفص عن عاصم - مرتل","server":"https://cdn.mp3quran.net/audio/mahmoud-husary/r6/","surah_total":114,"surah_list":"1,2"},
   {"id":7,"name":"حفص عن عاصم - المصحف المجود","server":"https://cdn.mp3quran.net/audio/mahmoud-husary/r7/","surah_total":114,"surah_list":"1,2"}]},
 {"id":112,"name":"محمد صديق المنشاوي","moshaf":[
   {"id":4,"name":"حفص عن عاصم - مرتل","server":"https://cdn.mp3quran.net/audio/minshawi/r4/","surah_total":114,"surah_list":"1,2"}]},
 {"id":125,"name":"مصطفى إسماعيل","moshaf":[
   {"id":2,"name":"حفص عن عاصم - المصحف المجود","server":"https://cdn.mp3quran.net/audio/mustafa-ismail/r2/","surah_total":114,"surah_list":"1,2"}]},
 {"id":241,"name":"محمد رفعت","moshaf":[
   {"id":1,"name":"حفص عن عاصم - مرتل","server":"https://cdn.mp3quran.net/audio/muhammad-refaat/r1/","surah_total":114,"surah_list":"1,2"}]},
 {"id":106,"name":"محمد الطبلاوي","moshaf":[
   {"id":2,"name":"حفص عن عاصم - مرتل","server":"https://cdn.mp3quran.net/audio/muhammad-tablawi/r2/","surah_total":114,"surah_list":"1,2"}]},
 {"id":9,"name":"أحمد نعينع","moshaf":[
   {"id":1,"name":"حفص عن عاصم - مرتل","server":"https://cdn.mp3quran.net/audio/ahmad-naina/r1/","surah_total":114,"surah_list":"1,2"}]},
 {"id":3,"name":"عبد الرحمن السديس","moshaf":[
   {"id":1,"name":"حفص عن عاصم - مرتل","server":"https://cdn.mp3quran.net/audio/sudais/r1/","surah_total":114,"surah_list":"1,2"}]}
]}
''';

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
      builder: (context, inner) => IslamicBackground(child: inner!),
      home: child,
    );

void main() {
  setUpAll(_loadFonts);

  testWidgets('the audio library', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(ProviderScope(
      overrides: [
        audioCatalogueProvider.overrideWith((ref) async => parseReciters(_sample)),
      ],
      child: _wrap(const Scaffold(
        backgroundColor: Colors.transparent,
        body: AudioLibraryScreen(),
      )),
    ));
    // The portraits are assets: decode them before the frame, or the still
    // catches six empty squares.
    await tester.runAsync(() async {
      final context = tester.element(find.byType(AudioLibraryScreen));
      for (final photo in reciterPhotos) {
        await precacheImage(AssetImage(photo.asset), context);
      }
    });
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    // Capture the whole app, not just the screen subtree: the screen's own
    // Scaffold is transparent, so a subtree capture loses the paper ground
    // and the still stops being a picture of what the phone shows.
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/audio_library_390.png'));
  });

  testWidgets('the bar with the audio library in it', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 240 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(ProviderScope(
      child: _wrap(const Scaffold(
        backgroundColor: Colors.transparent,
        body: Align(
          alignment: Alignment.bottomCenter,
          child: AppBottomNav(location: '/audio'),
        ),
      )),
    ));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    await expectLater(find.byType(AppBottomNav),
        matchesGoldenFile('goldens/audio_nav_390.png'));
  });

  testWidgets('the icon set at real size', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 280 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const used = [
      AppIcon.home,
      AppIcon.prayer,
      AppIcon.quran,
      AppIcon.adhkar,
      AppIcon.headphones,
      AppIcon.sections,
      AppIcon.mic,
      AppIcon.mushafOpen,
      AppIcon.play,
      AppIcon.stop,
      AppIcon.pause,
      AppIcon.back,
      AppIcon.next,
      AppIcon.download,
      AppIcon.check,
      AppIcon.trash,
      AppIcon.search,
      AppIcon.chevron,
    ];

    await tester.pumpWidget(ProviderScope(
      child: _wrap(Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 14,
                runSpacing: 12,
                children: [
                  for (final icon in used)
                    AppIconView(icon, size: 24, color: AppColors.textPrimary),
                ],
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 16,
                runSpacing: 14,
                children: [
                  for (final icon in used)
                    AppIconView(icon, size: 34, color: AppColors.mutedGold),
                ],
              ),
            ],
          ),
        ),
      )),
    ));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    await expectLater(find.byType(Scaffold),
        matchesGoldenFile('goldens/audio_icons_390.png'));
  });

  for (final direction in const [
    ShelfStyle.rows,
    ShelfStyle.mosaic,
    ShelfStyle.tickets,
  ]) {
    testWidgets('the shelf as ${direction.name}', (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(ProviderScope(
        overrides: [
          audioCatalogueProvider
              .overrideWith((ref) async => parseReciters(_sample)),
        ],
        child: _wrap(Scaffold(
          backgroundColor: Colors.transparent,
          body: AudioLibraryScreen(style: direction),
        )),
      ));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 120));
      }
      await expectLater(find.byType(AudioLibraryScreen),
          matchesGoldenFile('goldens/audio_shelf_${direction.name}_390.png'));
    });
  }
}
