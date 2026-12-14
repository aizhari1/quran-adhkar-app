import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_adhkar_app/core/theme/app_theme.dart';
import 'package:quran_adhkar_app/features/seerah/data/seerah_repository.dart';
import 'package:quran_adhkar_app/features/seerah/presentation/seerah_book_screen.dart';
import 'package:quran_adhkar_app/features/seerah/presentation/seerah_narration_screen.dart';
import 'package:quran_adhkar_app/features/seerah/presentation/seerah_screen.dart';

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    loader.addFont(Future.value(
        ByteData.view(Uint8List.fromList(File(path).readAsBytesSync()).buffer)));
  }
  await loader.load();
}

final _collection = parseSeerahCollection(
    File('assets/seerah/seerah.json').readAsStringSync());

Widget _wrap(Widget child) => ProviderScope(
      overrides: [
        seerahProvider.overrideWith((ref) async => _collection),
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

  test('the path is three books in the source order, 646 narrations', () {
    expect(_collection.books.length, 3);
    expect(_collection.books.map((b) => b.book), [1, 61, 64]);
    expect(_collection.books.map((b) => b.narrations.length), [7, 151, 488]);
    expect(_collection.total, 646);
    for (final book in _collection.books) {
      expect(book.narrations.first.text, isNotEmpty);
      expect(book.narrations.first.number, greaterThan(0));
    }
  });

  test('a card previews the end of the narration, not the chain', () {
    final book = _collection.books[1];
    final long = book.narrations.first;
    expect(long.preview.startsWith('…'), isTrue);
    expect(long.text.endsWith(long.preview.substring(1)), isTrue);
    // The head of a narration is its isnad; the preview must not be that.
    expect(long.preview.startsWith('حدثنا'), isFalse);
  });

  testWidgets('the path, a book, and one narration at 390', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(const SeerahScreen()));
    await settle(tester);
    expect(find.textContaining('٦٤٦'), findsOneWidget);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/seerah_path_390.png'));

    // Pushed through the navigator, so the app bar's own back arrow is in the
    // still the way it will be in the app.
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.push(MaterialPageRoute<void>(
        builder: (_) => const SeerahBookScreen(book: 61)));
    await settle(tester);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/seerah_book_390.png'));

    nav.push(MaterialPageRoute<void>(
        builder: (_) => SeerahNarrationScreen(
            book: 61, number: _collection.books[1].narrations.first.number)));
    await settle(tester);
    // The first narration has nothing before it, so only التالي shows.
    expect(find.text('التالي'), findsOneWidget);
    expect(find.text('السابق'), findsNothing);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/seerah_narration_390.png'));

    // A narration in the middle of the book has both.
    nav.pop();
    await settle(tester);
    nav.push(MaterialPageRoute<void>(
        builder: (_) => SeerahNarrationScreen(
            book: 61, number: _collection.books[1].narrations[1].number)));
    await settle(tester);
    expect(find.text('السابق'), findsOneWidget);
    expect(find.text('التالي'), findsOneWidget);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/seerah_narration_mid_390.png'));
  });
}
