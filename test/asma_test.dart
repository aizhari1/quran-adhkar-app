// The names section: the data is one narration's own enumeration, so the tests
// check the count, the two multi-word entries, and that the screen says out
// loud what the source says about that narration.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_adhkar_app/core/theme/app_theme.dart';
import 'package:quran_adhkar_app/features/asma/data/asma_repository.dart';
import 'package:quran_adhkar_app/features/asma/presentation/asma_screen.dart';

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    loader.addFont(Future.value(
        ByteData.view(Uint8List.fromList(File(path).readAsBytesSync()).buffer)));
  }
  await loader.load();
}

final _collection = parseAsmaCollection(
    File('assets/asma/asma.json').readAsStringSync());

Widget _wrap(Widget child) => ProviderScope(
      overrides: [
        asmaCollectionProvider.overrideWith((ref) async => _collection),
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
    await _loadFont('ScheherazadeNew', ['assets/fonts/ScheherazadeNew-Regular.ttf']);
    await _loadFont('IBMPlexSansArabic', [
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Medium.ttf',
      'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
    ]);
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root != null) {
      final f = File(
          '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
      if (f.existsSync()) await _loadFont('MaterialIcons', [f.path]);
    }
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }
  }

  test('the enumeration carries ninety-nine names', () {
    expect(_collection.names.length, 99);
    expect(_collection.names.first, 'اللَّهُ');
    expect(_collection.names.last, 'الصَّبُورُ');
  });

  test('the two multi-word entries stay one name each', () {
    expect(_collection.names[83], 'مَالِكُ الْمُلْكِ');
    expect(_collection.names[84], 'ذُو الْجَلاَلِ وَالإِكْرَامِ');
  });

  test('the source verdict travels with the list', () {
    expect(_collection.enumerationVerdict, 'ضعيف');
    expect(_collection.promiseGrades.map((g) => g.grade), contains('صحيح'));
    expect(_collection.imamsWords, isNotEmpty);
  });

  testWidgets('the screen shows the promise and the verdict', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(const AsmaScreen()));
    await settle(tester);

    expect(find.text('أسماء الله الحسنى'), findsWidgets);
    expect(find.textContaining('حكم المصدر عليها: ${_collection.enumerationVerdict}'), findsOneWidget);
    expect(find.text(_collection.names.first), findsOneWidget);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/asma_390.png'));

    // The sheet carries the imam's own words and each grader's verdict.
    await tester.tap(find.byIcon(Icons.info_outline));
    await settle(tester);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/asma_notes_390.png'));
  });
}
