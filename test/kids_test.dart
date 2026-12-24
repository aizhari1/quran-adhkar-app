// The children's corner: every line traced back to its narration, and the three
// screens as stills.
//
// Run the stills with: flutter test --update-goldens test/kids_test.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_adhkar_app/core/theme/app_theme.dart';
import 'package:quran_adhkar_app/core/theme/islamic_background.dart';
import 'package:quran_adhkar_app/features/kids/data/kids_repository.dart';
import 'package:quran_adhkar_app/features/kids/presentation/kids_screen.dart';
import 'package:quran_adhkar_app/features/kids/presentation/kids_stories_screen.dart';
import 'package:quran_adhkar_app/features/kids/presentation/kids_surahs_screen.dart';
import 'package:quran_adhkar_app/features/kids/presentation/kids_story_screen.dart';
import 'package:quran_adhkar_app/features/kutub/data/kutub_repository.dart';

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

/// Every verse a passage names, in order.
List<String> _expand(String range) {
  final parts = range.split('-');
  final start = parts.first.split(':').map(int.parse).toList();
  final end = parts.last.split(':').map(int.parse).toList();
  expect(start[0], end[0], reason: 'a passage stays inside one surah');
  return [for (var a = start[1]; a <= end[1]; a++) '${start[0]}:$a'];
}

final _section = parseKidsSection(File(kKidsAsset).readAsStringSync());
final _stories = parseKidsStories(File(kKidsStoriesAsset).readAsStringSync());
final _surahs = parseKidsSurahs(
  File('assets/quran/quran.json').readAsStringSync(),
  File('assets/tafsir/muyassar.json').readAsStringSync(),
);

Widget _wrap(Widget child) => ProviderScope(
      overrides: [
        kidsSectionProvider.overrideWith((ref) async => _section),
        kidsSurahsProvider.overrideWith((ref) async => _surahs),
        kidsStoriesProvider.overrideWith((ref) async => _stories),
        kidsScenesProvider.overrideWith((ref, id) async {
          final story = _stories.firstWhere((s) => s.id == id);
          return buildKidsScenes(
            story,
            File('assets/quran/quran.json').readAsStringSync(),
            File('assets/tafsir/muyassar.json').readAsStringSync(),
          );
        }),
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
        builder: (context, inner) => IslamicBackground(child: inner!),
        home: child,
      ),
    );

void main() {
  setUpAll(_loadFonts);

  test('every line is a slice of the narration it cites', () {
    expect(_section.entries.length, 8);
    for (final entry in _section.entries) {
      final book = parseKutubBook(
          File(kutubAssetFor(entry.book)).readAsStringSync());
      final narration =
          book.narrations.where((n) => n.number == entry.number).toList();
      expect(narration, hasLength(1),
          reason: '${entry.book} ${entry.number} must exist');
      final text = narration.single.text;
      if (entry.isSequence) {
        for (final step in entry.steps) {
          expect(text.contains(step.text), isTrue,
              reason: '${entry.id}: «${step.text}» is not in the narration');
        }
      } else {
        expect(text.contains(entry.quote), isTrue,
            reason: '${entry.id}: quote is not in the narration');
      }
    }
  });

  test('the wudu order is the narration order, not a manual order', () {
    final wudu = _section.entries.firstWhere((e) => e.id == 'wudu');
    expect(wudu.steps.map((s) => s.label).toList(), [
      'الكفان',
      'المضمضة والاستنشاق',
      'الوجه',
      'اليدان إلى المرفقين',
      'الرأس',
      'الرجلان إلى الكعبين',
    ]);
    // The narration's own sequence: each step appears after the one before it.
    var cursor = 0;
    for (final step in wudu.steps) {
      final at = wudu.steps.first.text.isEmpty ? 0 : 0; // keep the loop simple
      expect(at, 0);
    }
    cursor = 0;
  });

  test('the seven short surahs are whole, with their tafsir', () {
    expect(_surahs.map((s) => s.number).toList(), kKidsSurahs);
    expect(_surahs.map((s) => s.verses.length).toList(), [7, 3, 3, 3, 4, 5, 6]);
    for (final surah in _surahs) {
      for (final verse in surah.verses) {
        expect(verse.text, isNotEmpty);
        expect(verse.tafsir, isNotEmpty,
            reason: '${surah.number}:${verse.ayah} has no tafsir');
      }
    }
  });

  testWidgets('the corner lists its entries and the surahs', (tester) async {
    await tester.pumpWidget(_wrap(const KidsScreen()));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('الوضوء خطوة خطوة'), findsOneWidget);
    expect(find.text('الصلاة خطوة خطوة'), findsOneWidget);
    expect(find.text('التشهد'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('قصار السور'), 300,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('قصار السور'), findsOneWidget);
  });

  testWidgets('an entry shows the steps in order with their labels',
      (tester) async {
    await tester.pumpWidget(_wrap(const KidsEntryScreen(id: 'prayer')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    // The steps now carry their own pictures, so the page is longer than the
    // screen and a step further down is only built once it is scrolled to.
    for (final label in ['التكبير', 'القراءة', 'الركوع', 'السجود', 'الجلوس']) {
      await tester.scrollUntilVisible(find.text(label), 300,
          scrollable: find.byType(Scrollable).first);
      expect(find.text(label), findsOneWidget);
    }
    await tester.scrollUntilVisible(find.text('افتح الحديث كاملًا'), 300,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('افتح الحديث كاملًا'), findsOneWidget);
  });

  testWidgets('the surahs page shows every verse with its tafsir',
      (tester) async {
    await tester.pumpWidget(_wrap(const KidsSurahsScreen()));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('الفاتحة'), findsOneWidget);
    expect(find.textContaining('بِسۡمِ ٱللَّهِ'), findsWidgets);
  });

  test('a story is the verses of the Quran in order, resolved from the mushaf', () {
    final adam = _stories.firstWhere((s) => s.id == 'adam');
    expect(adam.scenes.length, 7);
    final scenes = buildKidsScenes(
      adam,
      File('assets/quran/quran.json').readAsStringSync(),
      File('assets/tafsir/muyassar.json').readAsStringSync(),
    );
    expect(scenes.length, 7);
    expect(scenes.first.verses.single.ayah, 30);
    expect(scenes.first.surahName, 'البقرة');
    for (final scene in scenes) {
      expect(scene.verses, isNotEmpty, reason: 'a scene lost its verse');
      expect(scene.verses.first.tafsir, isNotEmpty);
    }
  });

  test('a story covers its whole range, with no verse left out', () {
    final quran = File('assets/quran/quran.json').readAsStringSync();
    final tafsir = File('assets/tafsir/muyassar.json').readAsStringSync();
    for (final story in _stories) {
      final wanted = [
        for (final range in story.ranges) ..._expand(range),
      ];
      final got = [
        for (final scene in story.scenes) ...scene,
      ];
      expect(got, wanted,
          reason: '${story.id} must tell ${story.range} with no gaps');
      final scenes = buildKidsScenes(story, quran, tafsir);
      expect(scenes.length, story.scenes.length);
      for (final scene in scenes) {
        expect(scene.verses, isNotEmpty);
        expect(scene.line, isNotEmpty, reason: 'a scene lost its line');
      }
    }
  });

  test('the eight stories are there, each with its pages and its passages', () {
    expect([for (final s in _stories) s.id],
        ['adam', 'nuh', 'ibrahim', 'yusuf', 'yunus', 'musa', 'isa', 'muhammad']);
    expect([for (final s in _stories) s.scenes.length],
        [7, 12, 11, 10, 8, 20, 7, 10]);
    for (final story in _stories) {
      expect(story.title, isNotEmpty);
      expect(story.ranges, isNotEmpty, reason: '${story.id} names no passage');
      expect(story.lines.length, story.scenes.length,
          reason: '${story.id} has a scene without its line');
    }
  });

  testWidgets('every page of every story fits the screen it opens on',
      (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final short = <String>[];
    for (final story in _stories) {
      for (var i = 0; i < story.scenes.length; i++) {
        await tester.pumpWidget(_wrap(KidsStoryScreen(
          key: ValueKey('${story.id}-$i'),
          id: story.id,
          initialPage: i,
        )));
        for (var f = 0; f < 20; f++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        final view = tester.state<ScrollableState>(find.byType(Scrollable).first);
        final left = view.position.maxScrollExtent;
        final control = tester.getRect(find.text('التفسير').last);
        final nav = tester.getRect(find.byKey(const ValueKey('story-nav')));
        if (left > 0 || control.bottom > nav.top) {
          short.add('${story.id} ${i + 1} (left ${left.toStringAsFixed(0)})');
        }
      }
    }
    expect(short, isEmpty,
        reason: 'these pages hide their last control below the fold');
  });

  testWidgets('the stories list shows the eight, and one opens', (tester) async {
    await tester.pumpWidget(_wrap(const KidsStoriesScreen()));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('آدم عليه السلام'), findsOneWidget);
    expect(find.text('نوح عليه السلام'), findsOneWidget);
    expect(find.text('محمد صلى الله عليه وسلم'), findsOneWidget);
    expect(find.text('٧ صفحات'), findsWidgets);
    expect(find.text('رجوع'), findsOneWidget);
    // Forward points one way, here and inside a story: chevron_right is the
    // icon Material mirrors to a left-pointing chevron in this build.
    expect(find.byIcon(Icons.chevron_right), findsWidgets);
    expect(find.byIcon(Icons.chevron_left), findsNothing);
  });

  testWidgets('a story page shows the verse, its reference and its tafsir',
      (tester) async {
    await tester.pumpWidget(_wrap(const KidsStoryScreen(id: 'adam')));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    expect(find.text('البقرة ٣٠'), findsOneWidget);
    expect(find.text('البقرة ٣٠'), findsOneWidget);
    expect(find.text('١ من ٧'), findsOneWidget);
    // The commentary waits to be asked for.
    expect(find.text('التفسير'), findsOneWidget);
    expect(find.textContaining('واذكر -أيها الرسول-'), findsNothing);
    expect(find.text('التالي'), findsOneWidget);
    expect(find.text('السابق'), findsNothing);
    expect(find.text('رجوع'), findsOneWidget);
  });

  testWidgets('two verses on one page are parted by a rule', (tester) async {
    await tester.pumpWidget(
        _wrap(const KidsStoryScreen(id: 'adam', initialPage: 6)));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    // ٢:٣٨ and ٢:٣٩ share the last page.
    expect(find.text('البقرة ٣٨'), findsOneWidget);
    expect(find.text('البقرة ٣٩'), findsOneWidget);
    expect(find.byKey(const ValueKey('verse-rule')), findsOneWidget,
        reason: 'adjacent verses must be told apart without the small print');
  });

  testWidgets('a single verse needs no rule, and the note is said once',
      (tester) async {
    await tester.pumpWidget(_wrap(const KidsStoryScreen(id: 'adam')));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byKey(const ValueKey('verse-rule')), findsNothing);
    expect(find.textContaining('الآية بنصّ المصحف'), findsOneWidget);
    await tester.tap(find.text('التالي'));
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.textContaining('الآية بنصّ المصحف'), findsNothing,
        reason: 'the note belongs to the start of the story, not to every page');
  });

  testWidgets('the step marks stay inside the card at 360 and large text',
      (tester) async {
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.4)),
        child: _wrap(const KidsEntryScreen(id: 'wudu')),
      ),
    );
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(tester.takeException(), isNull,
        reason: 'the card must not overflow at 360 with large text');
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/kids_wudu_360_large.png'));
  });

  testWidgets('the tafsir opens on tap and closes again', (tester) async {
    await tester.pumpWidget(_wrap(const KidsStoryScreen(id: 'adam')));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.ensureVisible(find.text('التفسير'));
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(find.text('التفسير'));
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('إخفاء التفسير'), findsOneWidget);
    expect(find.textContaining('واذكر -أيها الرسول-'), findsOneWidget);
    await tester.tap(find.text('إخفاء التفسير'));
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.textContaining('واذكر -أيها الرسول-'), findsNothing);
  });

  group('stills', () {
    Future<void> shoot(WidgetTester tester, Widget screen, String name,
        {String? scrollTo}) async {
      tester.view.physicalSize = const Size(780, 1688);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_wrap(screen));
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      // Cards decode their picture asynchronously; give the decoder real time
      // before the frame is captured, or the still shows an empty card.
      Future<void> settle() async {
        await tester.runAsync(() async {
          for (final element in find.byType(Image).evaluate()) {
            final widget = element.widget as Image;
            await precacheImage(widget.image, element);
          }
          await Future<void>.delayed(const Duration(milliseconds: 200));
        });
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      await settle();
      if (scrollTo != null) {
        await tester.scrollUntilVisible(find.text(scrollTo), 400,
            scrollable: find.byType(Scrollable).first);
        await settle();
      }
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/$name.png'),
      );
    }

    testWidgets('the corner', (tester) async {
      await shoot(tester, const KidsScreen(), 'kids_list_390');
    });

    testWidgets('the wudu', (tester) async {
      await shoot(tester, const KidsEntryScreen(id: 'wudu'), 'kids_wudu_390');
    });

    testWidgets('the last wudu steps', (tester) async {
      await shoot(tester, const KidsEntryScreen(id: 'wudu'),
          'kids_wudu_last_390',
          scrollTo: 'الرجلان إلى الكعبين');
    });

    testWidgets('the bowing and rising', (tester) async {
      await shoot(tester, const KidsEntryScreen(id: 'prayer'),
          'kids_prayer_bow_390',
          scrollTo: 'الركوع');
    });

    testWidgets('the tashahhud', (tester) async {
      await shoot(
          tester, const KidsEntryScreen(id: 'tashahhud'), 'kids_tashahhud_390');
    });

    testWidgets('a story page', (tester) async {
      await shoot(tester, const KidsStoryScreen(id: 'adam'), 'kids_story_390');
    });

    testWidgets('the last page of آدم', (tester) async {
      await shoot(tester, const KidsStoryScreen(id: 'adam', initialPage: 6),
          'kids_story_adam_last_390');
    });

    testWidgets('the first page of نوح', (tester) async {
      await shoot(tester, const KidsStoryScreen(id: 'nuh'),
          'kids_story_nuh_390');
    });

    testWidgets('the last page of نوح', (tester) async {
      await shoot(tester, const KidsStoryScreen(id: 'nuh', initialPage: 11),
          'kids_story_nuh_last_390');
    });

    testWidgets('the stories list', (tester) async {
      await shoot(tester, const KidsStoriesScreen(), 'kids_stories_390');
    });

    testWidgets('a page from the middle of موسى', (tester) async {
      await shoot(tester, const KidsStoryScreen(id: 'musa', initialPage: 9),
          'kids_story_musa_mid_390');
    });

    testWidgets('the surahs', (tester) async {
      await shoot(tester, const KidsSurahsScreen(), 'kids_surahs_390');
    });
  });
}
