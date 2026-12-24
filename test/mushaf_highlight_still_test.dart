// The printed page with the recitation band on the ayah being recited, at a
// phone's width. Rendered on its own so the band can be judged against the
// words it is supposed to cover before anything is said about it.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_adhkar_app/features/quran/mushaf/data/ayah_map.dart';
import 'package:quran_adhkar_app/features/quran/mushaf/data/ayah_x.dart';
import 'package:quran_adhkar_app/features/quran/mushaf/presentation/mushaf_pages_screen.dart';

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    loader.addFont(Future.value(
        ByteData.view(Uint8List.fromList(File(path).readAsBytesSync()).buffer)));
  }
  await loader.load();
}

void main() {
  setUpAll(() async {
    await _loadFont('Amiri', ['assets/fonts/Amiri-Regular.ttf']);
    await _loadFont('IBMPlexSansArabic', [
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Medium.ttf',
      'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
    ]);
  });

  testWidgets('the band on the ayah being recited', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // The page and its map are assets: they decode on the real event loop, so
    // the still has to wait for them or it photographs an empty page.
    await tester.runAsync(() async {
      await AyahMap.load();
      await AyahX.load();
    });

    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFFF7F2E6),
        body: MushafPageSheet(
          page: 3,
          highlight: const AyahRef(surah: 2, ayah: 7),
        ),
      ),
    ));
    await tester.runAsync(() async {
      await precacheImage(
        const AssetImage('assets/mushaf/p3.webp'),
        tester.element(find.byType(MushafPageSheet)),
      );
    });
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    await expectLater(find.byType(MushafPageSheet),
        matchesGoldenFile('goldens/mushaf_highlight_390.png'));
  });
}
