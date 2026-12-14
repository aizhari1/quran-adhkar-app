// The six books: the data, the normalisation, the cross-book search, and the
// three screens as stills.
//
// Run the stills with: flutter test --update-goldens test/kutub_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_adhkar_app/core/format/arabic_search.dart';
import 'package:quran_adhkar_app/core/theme/app_theme.dart';
import 'package:quran_adhkar_app/core/theme/islamic_background.dart';
import 'package:quran_adhkar_app/features/kutub/data/kutub_repository.dart';
import 'package:quran_adhkar_app/features/kutub/presentation/kutub_book_screen.dart';
import 'package:quran_adhkar_app/features/kutub/presentation/kutub_hadith_screen.dart';
import 'package:quran_adhkar_app/features/kutub/presentation/kutub_screen.dart';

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
  await _loadFont('IBMPlexSansArabic', [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
  ]);
  await _loadFont('ScheherazadeNew', ['assets/fonts/ScheherazadeNew-Regular.ttf']);
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) {
    final icons =
        File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) await _loadFont('MaterialIcons', [icons.path]);
  }
}

/// The bundled assets are real file I/O, which a widget test will not run while
/// it pumps, so the library reads the same files synchronously and is injected.
KutubLibrary _diskLibrary() =>
    KutubLibrary(load: (path) async => File(path).readAsStringSync());

Widget _wrap(Widget child, KutubLibrary library) => ProviderScope(
      overrides: [kutubLibraryProvider.overrideWithValue(library)],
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
        home: child,
      ),
    );

/// Two short books, so the search can be tested without parsing 36 MB.
KutubLibrary _smallLibrary() {
  final shelf = {
    'title': 'الكتب الستة',
    'source': 'test',
    'license': 'Unlicense',
    'fetched': '2026-12-14',
    'books': [
      {
        'id': 'one',
        'name_ar': 'صحيح البخاري',
        'author_ar': 'الإمام البخاري',
        'count': 2,
      },
      {
        'id': 'two',
        'name_ar': 'سنن أبي داود',
        'author_ar': 'الإمام أبو داود',
        'count': 1,
      },
    ],
  };
  final one = {
    'collection': {
      'id': 'one',
      'name_ar': 'صحيح البخاري',
      'author_ar': 'الإمام البخاري',
      'count': 2,
    },
    'hadiths': [
      {
        'n': 1,
        't': 'حَدَّثَنَا الْحُمَيْدِيُّ قَالَ : إِنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ، '
            'وَإِنَّمَا لِكُلِّ امْرِئٍ مَا نَوَى.',
      },
      {'n': 2, 't': 'حَدَّثَنَا عَبْدُ اللَّهِ قَالَ : الصَّلَاةُ نُورٌ.'},
    ],
  };
  final two = {
    'collection': {
      'id': 'two',
      'name_ar': 'سنن أبي داود',
      'author_ar': 'الإمام أبو داود',
      'count': 1,
    },
    'hadiths': [
      {'n': '402.2', 't': 'حَدَّثَنَا مُسَدَّدٌ قَالَ : إِنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ.'},
    ],
  };
  return KutubLibrary(load: (path) async {
    if (path.endsWith('_index.json')) return _json(shelf);
    if (path.contains('/one.json')) return _json(one);
    return _json(two);
  });
}

String _json(Object value) => jsonEncode(value);

void main() {
  setUpAll(_loadFonts);

  test('normalisation folds diacritics and letter shapes', () {
    expect(plainArabic('ٱلرَّحۡمَٰنِ'), 'الرحمن');
    expect(plainArabic('الصَّلَاة'), plainArabic('الصلاه'));
    expect(plainArabic('إِبْرَاهِيم'), plainArabic('ابراهيم'));
    expect(plainArabic('سُلَيْمَان'), plainArabic('سليمان'));
    expect(plainArabic('  '), '  ');
  });

  test('the shelf is the six books in order, 34,532 rows', () {
    final shelf = parseKutubShelf(
        File(kKutubIndexAsset).readAsStringSync());
    expect(shelf.books.map((b) => b.id).toList(),
        ['bukhari', 'muslim', 'abudawud', 'tirmidhi', 'nasai', 'ibnmajah']);
    expect(shelf.books.map((b) => b.count).toList(),
        [7589, 7563, 5274, 3998, 5765, 4343]);
    expect(shelf.total, 34532);
    expect(shelf.books.first.nameAr, 'صحيح البخاري');
  });

  test('the printed numbering matches the published counts', () {
    // Rows whose number is a whole number are the collection's own hadith
    // numbers; the x.2 rows are the parts of a split narration, which published
    // counts do not count separately.
    const published = {
      'bukhari': 7563,
      'muslim': 7563,
      'abudawud': 5274,
      'tirmidhi': 3956,
      'nasai': 5758,
      'ibnmajah': 4341,
    };
    for (final entry in published.entries) {
      final book = parseKutubBook(
          File(kutubAssetFor(entry.key)).readAsStringSync());
      final whole =
          book.narrations.where((n) => !n.number.contains('.')).length;
      expect(whole, entry.value, reason: entry.key);
    }
  });

  test('a card previews the matn, not the chain', () {
    final book = parseKutubBook(File(kutubAssetFor('bukhari')).readAsStringSync());
    for (final narration in book.narrations.take(40)) {
      final preview = narration.preview;
      expect(preview.startsWith('…'), isTrue);
      expect(plainArabic(preview).startsWith('حدثنا'), isFalse,
          reason: 'preview opens with the isnad');
      // The preview is the source's own tail, not a rewrite of it.
      expect(narration.text.endsWith(preview.substring(1)), isTrue);
    }
  });

  test('the text is the source text, harakat and all', () {
    final book = parseKutubBook(File(kutubAssetFor('bukhari')).readAsStringSync());
    expect(book.narrations.first.number, '1');
    expect(plainArabic(book.narrations.first.text),
        contains('انما الاعمال بالنيات'));
    expect(book.narrations.first.text.length, greaterThan(500));
    // Vocalised as the source prints it: the harakat are still there.
    expect(RegExp(r'[\u064B-\u0652]').hasMatch(book.narrations.first.text),
        isTrue);
  });

  test('search finds the phrase in every book that carries it', () async {
    final library = _diskLibrary();
    final hits = await library.search('الأعمال بالنيات');
    final where = hits.map((h) => '${h.book.id}:${h.number}').toSet();
    expect(where.contains('bukhari:1'), isTrue);
    expect(hits.map((h) => h.book.id).toSet().length, greaterThanOrEqualTo(3));
    // The snippet is the source's own words, not the normalised comparison.
    expect(plainArabic(hits.first.snippet), contains('الاعمال'));
    expect(hits.first.match, isNotEmpty);
    expect(RegExp(r'[\u064B-\u0652]').hasMatch(hits.first.snippet), isTrue);
  });

  test('a query written without hamza or harakat still finds the text', () async {
    final library = _smallLibrary();
    final hits = await library.search('انما الاعمال بالنيات');
    expect(hits.length, 2);
    expect(hits.first.book.nameAr, 'صحيح البخاري');
    expect(hits.first.number, '1');
    expect(hits.first.before + hits.first.match + hits.first.after,
        hits.first.snippet);
    expect(plainArabic(hits.first.match), contains('الاعمال'));
    expect(hits.last.number, '402.2');
  });

  test('search ignores a query with no letters', () async {
    final library = _smallLibrary();
    expect(await library.search('   '), isEmpty);
  });

  testWidgets('the shelf lists the six books', (tester) async {
    await tester.pumpWidget(_wrap(const KutubScreen(), _smallLibrary()));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('صحيح البخاري'), findsOneWidget);
    expect(find.text('سنن أبي داود'), findsOneWidget);
    expect(find.textContaining('٣ حديثًا'), findsOneWidget);
  });

  testWidgets('typing searches and a result carries book and number',
      (tester) async {
    await tester.pumpWidget(_wrap(const KutubScreen(), _smallLibrary()));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byType(TextField), 'الأعمال بالنيات');
    await tester.pump(const Duration(milliseconds: 300));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 30));
    }
    expect(find.textContaining('صحيح البخاري · الحديث ١'), findsOneWidget);
    expect(find.textContaining('سنن أبي داود · الحديث ٤٠٢.٢'), findsOneWidget);
  });

  testWidgets('the reader shows the whole text and steps through the book',
      (tester) async {
    await tester.pumpWidget(
        _wrap(const KutubHadithScreen(book: 'one', index: 0), _smallLibrary()));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('الْحُمَيْدِيُّ'), findsOneWidget);
    expect(find.text('التالي'), findsOneWidget);
    expect(find.text('السابق'), findsNothing);
  });

  group('stills', () {
    Future<void> shoot(
      WidgetTester tester,
      Widget screen,
      String name, {
      KutubLibrary? library,
      Size logical = const Size(390, 844),
    }) async {
      tester.view.physicalSize = Size(logical.width * 2, logical.height * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_wrap(screen, library ?? _diskLibrary()));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/$name.png'),
      );
    }

    testWidgets('shelf', (tester) async {
      await shoot(tester, const KutubScreen(), 'kutub_shelf_390');
    });

    testWidgets('search results', (tester) async {
      final library = _diskLibrary();
      tester.view.physicalSize = const Size(780, 1688);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_wrap(const KutubScreen(), library));
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.enterText(find.byType(TextField), 'الأعمال بالنيات');
      await tester.pump(const Duration(milliseconds: 300));
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 60));
      }
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/kutub_search_390.png'));
    });

    testWidgets('a book', (tester) async {
      await shoot(tester, const KutubBookScreen(book: 'bukhari'),
          'kutub_book_390');
    });

    testWidgets('a narration', (tester) async {
      await shoot(tester, const KutubHadithScreen(book: 'bukhari', index: 0),
          'kutub_hadith_390');
    });
  });
}
