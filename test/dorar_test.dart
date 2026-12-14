// The dorar door: the contract's fields, the states, and the stills.
//
// Run the stills with: flutter test --update-goldens test/dorar_test.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_adhkar_app/core/theme/app_theme.dart';
import 'package:quran_adhkar_app/features/dorar/data/dorar_repository.dart';
import 'package:quran_adhkar_app/features/kutub/data/kutub_repository.dart';
import 'package:quran_adhkar_app/features/dorar/presentation/dorar_screen.dart';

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

/// Their own documented example, field for field, so the screen is drawn from
/// the contract and not from a shape the app invented.
const _example = {
  'meta': {'query': 'النية', 'in': 'hadith', 'limit': 1, 'returned': 1},
  'data': [
    {
      'id': '45wXAdej',
      'text': 'إنما الأعمال بالنيات، وإنما لكل امرئ ما نوى…',
      'narrator': 'عمر بن الخطاب',
      'muhaddith': 'البخاري',
      'source': 'صحيح البخاري',
      'page_or_number': '1',
      'grade': '[صحيح]',
      'degree': 1,
      'takhrij': 'أخرجه أبو داود (2201)، وابن ماجه (4227)، والطحاوي في '
          '((شرح معاني الآثار)) (4650) واللفظ لهم.',
      'url': 'https://dorar.net/h/45wXAdej',
    }
  ],
};

class _FakeClient extends DorarClient {
  _FakeClient(this.result) : super(token: 'test');
  final DorarResult? result;
  int calls = 0;

  @override
  Future<DorarResult> search(String query) async {
    calls++;
    return result!;
  }
}

class _RefusingClient extends DorarClient {
  _RefusingClient(this.kind) : super(token: 'test');
  final DorarFailure kind;

  @override
  Future<DorarResult> search(String query) async => throw DorarException(kind);
}

Widget _wrap(Widget child, DorarClient client) => ProviderScope(
      overrides: [dorarClientProvider.overrideWithValue(client)],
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

Future<void> _type(WidgetTester tester, String query) async {
  await tester.enterText(find.byType(TextField), query);
  await tester.pump(const Duration(milliseconds: 450));
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 30));
  }
}

void main() {
  setUpAll(_loadFonts);

  test('the response is read with their field names', () {
    final result = DorarResult.fromJson(_example);
    expect(result.returned, 1);
    final hit = result.hits.single;
    expect(hit.id, '45wXAdej');
    expect(hit.narrator, 'عمر بن الخطاب');
    expect(hit.muhaddith, 'البخاري');
    expect(hit.source, 'صحيح البخاري');
    expect(hit.pageOrNumber, '1');
    expect(hit.grade, '[صحيح]');
    expect(hit.degree, 1);
    expect(hit.url, 'https://dorar.net/h/45wXAdej');
    expect(hit.takhrij, contains('أبو داود'));
  });

  test('no token is a named failure, not an empty result', () async {
    final client = DorarClient(token: '');
    expect(() => client.search('النية'),
        throwsA(isA<DorarException>().having((e) => e.kind, 'kind', DorarFailure.noToken)));
  });

  testWidgets('a result carries the source, the grade and the link',
      (tester) async {
    await tester.pumpWidget(
        _wrap(const DorarScreen(), _FakeClient(DorarResult.fromJson(_example))));
    await tester.pump(const Duration(milliseconds: 50));
    await _type(tester, 'النية');
    expect(find.textContaining('إنما الأعمال بالنيات'), findsOneWidget);
    expect(find.textContaining('الراوي: عمر بن الخطاب'), findsOneWidget);
    expect(find.textContaining('[صحيح]'), findsOneWidget);
    expect(find.text('المصدر: الدرر السنية'), findsOneWidget);
    expect(find.text('https://dorar.net/h/45wXAdej'), findsOneWidget);
  });

  testWidgets('ten results say ten and point at narrowing, not a more button',
      (tester) async {
    final ten = DorarResult(
      query: 'الصلاة',
      returned: 10,
      hits: [
        for (var i = 0; i < 10; i++)
          DorarHit(
            id: 'h$i',
            text: 'نصّ الحديث ${i + 1}',
            narrator: 'راوٍ',
            muhaddith: 'محدِّث',
            source: 'صحيح البخاري',
            pageOrNumber: '${i + 1}',
            grade: '[صحيح]',
            degree: 1,
            takhrij: '',
            url: 'https://dorar.net/h/h$i',
          ),
      ],
    );
    await tester.pumpWidget(_wrap(const DorarScreen(), _FakeClient(ten)));
    await tester.pump(const Duration(milliseconds: 50));
    await _type(tester, 'الصلاة');
    expect(find.textContaining('حدّ الاستجابة الواحدة'), findsOneWidget);
    expect(find.textContaining('المزيد'), findsNothing);
  });

  testWidgets('offline says the six books work and this door does not',
      (tester) async {
    await tester.pumpWidget(
        _wrap(const DorarScreen(), _RefusingClient(DorarFailure.offline)));
    await tester.pump(const Duration(milliseconds: 50));
    await _type(tester, 'النية');
    expect(find.textContaining('الكتب الستة تعمل بلا اتصال'), findsOneWidget);
  });

  testWidgets('a long narration and a long takhrij are never clipped',
      (tester) async {
    // Real text from the bundled corpus, so the length is a real length.
    final corpus = parseKutubBook(File(kutubAssetFor('bukhari')).readAsStringSync());
    final long = DorarResult(query: 'النية', returned: 1, hits: [
      DorarHit(
        id: 'long',
        text: corpus.narrations.first.text,
        narrator: 'عمر بن الخطاب',
        muhaddith: 'البخاري',
        source: 'صحيح البخاري',
        pageOrNumber: '1',
        grade: '[صحيح]',
        degree: 1,
        takhrij: 'أخرجه أبو داود (2201)، وابن ماجه (4227)، والطحاوي في '
            '((شرح معاني الآثار)) (4650) واللفظ لهم، ورواه الشافعي في '
            '((الرسالة))، وأحمد في ((المسند))، والدارمي، وابن حبان في '
            '((صحيحه))، والحاكم في ((المستدرك))، والبيهقي في ((السنن)).',
        url: 'https://dorar.net/h/45wXAdej',
      ),
    ]);
    await tester.pumpWidget(_wrap(const DorarScreen(), _FakeClient(long)));
    await tester.pump(const Duration(milliseconds: 50));
    await _type(tester, 'النية');

    final body = tester.widget<Text>(find
        .textContaining(corpus.narrations.first.text.substring(0, 25))
        .first);
    expect(body.maxLines, isNull,
        reason: 'the hadith text must not be capped');
    expect(body.overflow, isNull);

    final takhrij = tester.widget<Text>(
        find.textContaining('واللفظ لهم').first);
    expect(takhrij.maxLines, isNull, reason: 'the takhrij must not be capped');
    expect(takhrij.overflow, isNull);
  });

  group('stills', () {
    Future<void> shoot(WidgetTester tester, DorarClient client, String name,
        {String? query}) async {
      tester.view.physicalSize = const Size(780, 1688);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_wrap(const DorarScreen(), client));
      await tester.pump(const Duration(milliseconds: 50));
      if (query != null) await _type(tester, query);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/$name.png'),
      );
    }

    testWidgets('results', (tester) async {
      await shoot(tester, _FakeClient(DorarResult.fromJson(_example)),
          'dorar_results_390', query: 'النية');
    });

    testWidgets('a long narration', (tester) async {
      final corpus =
          parseKutubBook(File(kutubAssetFor('bukhari')).readAsStringSync());
      final long = DorarResult(query: 'النية', returned: 1, hits: [
        DorarHit(
          id: 'long',
          text: corpus.narrations.first.text,
          narrator: 'عمر بن الخطاب',
          muhaddith: 'البخاري',
          source: 'صحيح البخاري',
          pageOrNumber: '1',
          grade: '[صحيح]',
          degree: 1,
          takhrij: 'أخرجه أبو داود (2201)، وابن ماجه (4227)، والطحاوي في '
              '((شرح معاني الآثار)) (4650) واللفظ لهم، ورواه الشافعي في '
              '((الرسالة))، وأحمد في ((المسند))، والدارمي.',
          url: 'https://dorar.net/h/45wXAdej',
        ),
      ]);
      await shoot(tester, _FakeClient(long), 'dorar_long_390', query: 'النية');
    });

    testWidgets('before the token', (tester) async {
      await shoot(tester, _RefusingClient(DorarFailure.noToken),
          'dorar_no_token_390', query: 'النية');
    });
  });
}
