// شاشة التلاوة في الحالات الثلاث التي يقابلها القارئ: النموذج مش على
// التليفون، والنموذج بينزل، والنموذج جاهز. الصور بالحجم الحقيقي 390×844.
//
// Run with: flutter test --update-goldens test/recitation_still_test.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_adhkar_app/core/theme/app_theme.dart';
import 'package:quran_adhkar_app/features/recitation/presentation/recitation_view.dart';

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
      home: child,
    );

void _noop() {}

void main() {
  setUpAll(_loadFonts);

  Future<void> shoot(WidgetTester tester, RecitationView view,
      String name) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(view));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    expect(tester.takeException(), isNull);
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
  }

  testWidgets('before the model is on the phone', (tester) async {
    await shoot(
        tester,
        const RecitationView(
          surahName: 'الفاتحة',
          ayahs: <String>[],
          phase: RecitationPhase.absent,
          total: 36081762,
          onDownload: _noop,
        ),
        'recitation_model_absent_390');
  });

  testWidgets('while the model downloads', (tester) async {
    await shoot(
        tester,
        const RecitationView(
          surahName: 'الفاتحة',
          ayahs: <String>[],
          phase: RecitationPhase.downloading,
          received: 12998246,
          total: 36081762,
          onDownload: _noop,
        ),
        'recitation_model_downloading_390');
  });

  testWidgets('ready to listen', (tester) async {
    await shoot(
        tester,
        const RecitationView(
          surahName: 'الفاتحة',
          ayahs: <String>[],
          phase: RecitationPhase.ready,
          onStart: _noop,
        ),
        'recitation_ready_390');
  });
}
