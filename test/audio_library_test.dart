// The audio library's catalogue parsing and the numbers it shows, on a saved
// answer from mp3quran so the test never touches the network.
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quran_adhkar_app/features/audio/data/audio_library.dart';
import 'package:quran_adhkar_app/features/audio/presentation/audio_library_screen.dart';

const _sample = '''
{"reciters":[
 {"id":118,"name":"محمود خليل الحصري","moshaf":[
   {"id":6,"name":"حفص عن عاصم - مرتل","server":"https://cdn.mp3quran.net/audio/mahmoud-husary/r6/","surah_total":114,"surah_list":"1,2,3"},
   {"id":7,"name":"حفص عن عاصم - المصحف المجود","server":"https://cdn.mp3quran.net/audio/mahmoud-husary/r7/","surah_total":114,"surah_list":"1,2,3"}]},
 {"id":3,"name":"عبد الرحمن السديس","moshaf":[
   {"id":1,"name":"حفص عن عاصم - مرتل","server":"https://cdn.mp3quran.net/audio/sudais/r1","surah_total":114,"surah_list":"1,2,3"}]}
]}
''';


// Four readers chosen so each chip has a different answer: two of the radio
// generation (both also majors), one major who never read for the radio, and
// one whose name only looks like the radio generation because it ends in
// «سلامة».
const _shelfSample = '''
{"reciters":[
 {"id":118,"name":"محمود خليل الحصري","moshaf":[
   {"id":6,"name":"حفص عن عاصم - مرتل","server":"https://cdn.mp3quran.net/audio/mahmoud-husary/r6/","surah_total":114,"surah_list":"1,2"}]},
 {"id":30,"name":"عبدالباسط عبدالصمد","moshaf":[
   {"id":1,"name":"حفص عن عاصم - مرتل","server":"https://cdn.mp3quran.net/audio/abdulbasit/r1/","surah_total":114,"surah_list":"1,2"}]},
 {"id":3,"name":"عبد الرحمن السديس","moshaf":[
   {"id":1,"name":"حفص عن عاصم - مرتل","server":"https://cdn.mp3quran.net/audio/sudais/r1/","surah_total":114,"surah_list":"1,2"}]},
 {"id":99,"name":"ياسر سلامة","moshaf":[
   {"id":1,"name":"حفص عن عاصم - مرتل","server":"https://cdn.mp3quran.net/audio/yaser/r1/","surah_total":114,"surah_list":"1,2"}]}
]}
''';


/// The faces the app ships, loaded into the test.
///
/// flutter_test draws every glyph of an unloaded family in a square fallback
/// face. Arabic set that way is roughly a third wider than the real thing, so a
/// chip row that fits a 390-wide phone measures as if it overflows. Anything
/// about layout has to be measured with the real faces loaded.
Future<void> loadAppFonts() async {
  final plex = FontLoader('IBMPlexSansArabic');
  for (final f in const [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
  ]) {
    plex.addFont(rootBundle.load(f));
  }
  await plex.load();
  final amiri = FontLoader('Amiri')
    ..addFont(rootBundle.load('assets/fonts/Amiri-Regular.ttf'));
  await amiri.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('an edition refuses a surah it does not carry', () {
    // mp3quran answers a missing file with a redirect to another reciter, so
    // building the URL unchecked would play the wrong man under the right name.
    const edition = AudioEdition(
      id: 1,
      name: 'حفص عن عاصم - مرتل',
      server: 'https://cdn.mp3quran.net/audio/muhammad-refaat/r1/',
      surahs: [1, 10, 11],
    );
    expect(edition.has(1), isTrue);
    expect(edition.urlFor(1).toString(),
        'https://cdn.mp3quran.net/audio/muhammad-refaat/r1/001.mp3');
    // 32 is one of the 83 surahs محمد رفعت does not have.
    expect(edition.has(32), isFalse);
    expect(edition.urlFor(32), isNull);
  });

  test('the catalogue keeps each edition and its surah files', () {
    final list = parseReciters(_sample);
    expect(list.length, 2);
    // The majors come first, whatever order the API sent. Both men in this
    // sample are majors, so what is checked is the ordering rule and each
    // man's own facts, not which of two names sorts first in Arabic.
    expect(list.every((r) => r.isMajor), isTrue);
    final husary = list.firstWhere((r) => r.name == 'محمود خليل الحصري');
    final sudais = list.firstWhere((r) => r.name == 'عبد الرحمن السديس');
    expect(husary.isEgyptianRadio, isTrue);
    expect(sudais.isEgyptianRadio, isFalse);
    expect(husary.editions.length, 2);
    expect(husary.editions.first.style, 'مرتل');
    expect(husary.primary.style, 'مرتل');
    // A server without its trailing slash still builds a correct file name.
    expect(sudais.editions.first.urlFor(2).toString(),
        'https://cdn.mp3quran.net/audio/sudais/r1/002.mp3');
  });

  test('a name matches across the two spellings of it', () {
    // The source writes the family name joined; the list in the app was
    // written with a space. Both are the same man and the category has to see
    // that, or one space in a third party's data empties a tab.
    expect(isEgyptianRadioName('عبد الباسط عبد الصمد'), isTrue);
    expect(isMajorReaderName('عبد الرحمن السديس'), isTrue);
    expect(isMajorReaderName('محمد صديق المنشاوي'), isTrue);
    // A reader whose name merely ends like one of the radio generation is
    // still not one of them.
    expect(isEgyptianRadioName('ياسر سلامة'), isFalse);
    expect(isMajorReaderName('ياسر سلامة'), isFalse);
  });

  test('a size reads as a phone would say it', () {
    expect(formatBytes(360 * 1024), contains('كيلو'));
    expect(formatBytes(240 * 1024 * 1024), contains('ميجا'));
    expect(formatBytes(2 * 1024 * 1024 * 1024), contains('جيجا'));
  });

  testWidgets('the library shows the reciters and the filter chips',
      (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(ProviderScope(
      overrides: [
        audioCatalogueProvider.overrideWith((ref) async => parseReciters(_sample)),
      ],
      child: const MaterialApp(
        home: Scaffold(body: AudioLibraryScreen()),
      ),
    ));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    expect(find.text('قراء الإذاعة المصرية'), findsOneWidget);
    expect(find.text('الجميع'), findsOneWidget);
    expect(find.text('محمود خليل الحصري'), findsOneWidget);
    // The default shelf is the radio generation, so the other reader is hidden.
    expect(find.text('عبد الرحمن السديس'), findsNothing);
  });

  testWidgets('each of the three chips changes the list and the count',
      (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await loadAppFonts();

    await tester.pumpWidget(ProviderScope(
      overrides: [
        audioCatalogueProvider
            .overrideWith((ref) async => parseReciters(_shelfSample)),
      ],
      child: const MaterialApp(
        home: Scaffold(body: AudioLibraryScreen()),
      ),
    ));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }

    // How wide the chip row actually is with the app's own font: if this is
    // over the screen the row is a defect whatever the taps do.
    final row = find
        .descendant(
            of: find.byType(SingleChildScrollView),
            matching: find.byType(Row))
        .first;
    final rowWidth = tester.getSize(row).width;
    debugPrint('chip row width: ${rowWidth.toStringAsFixed(1)} of 390');
    expect(rowWidth, lessThanOrEqualTo(390.0),
        reason: 'the chip row is ${rowWidth.toStringAsFixed(1)} wide on a '
            '390-wide screen');

    // The radio generation: the two who read for it, and not the major who
    // did not, and not the reader whose name merely ends like one of them.
    expect(find.text('محمود خليل الحصري'), findsOneWidget);
    expect(find.text('عبدالباسط عبدالصمد'), findsOneWidget);
    expect(find.text('عبد الرحمن السديس'), findsNothing);
    expect(find.text('ياسر سلامة'), findsNothing);
    expect(find.text('٢ قارئ'), findsOneWidget);

    // The chips sit in a row that scrolls sideways, and in the harness the
    // fallback font draws the Arabic wider than the phone's does, so the second
    // chip can start off the edge. Bring it into view first.
    await tester.ensureVisible(find.text('كبار القراء'));
    await tester.pump();
    await tester.tap(find.text('كبار القراء'));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    expect(find.text('عبد الرحمن السديس'), findsOneWidget);
    expect(find.text('ياسر سلامة'), findsNothing);
    expect(find.text('٣ قارئ'), findsOneWidget);

    await tester.ensureVisible(find.text('الجميع'));
    await tester.pump();
    await tester.tap(find.text('الجميع'));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    expect(find.text('ياسر سلامة'), findsOneWidget);
    expect(find.text('٤ قارئ'), findsOneWidget);

    // The search narrows inside the chosen chip, not around it.
    await tester.enterText(find.byType(TextField), 'السديس');
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    expect(find.text('عبد الرحمن السديس'), findsOneWidget);
    expect(find.text('محمود خليل الحصري'), findsNothing);
    expect(find.text('١ قارئ'), findsOneWidget);
  });
}
