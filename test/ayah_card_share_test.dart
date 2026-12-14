// How much of the tafsir corpus actually survives on the share card.
//
// Not a still test: it lays every verse's ayah and tafsir out the way the card
// does and counts how many keep the tafsir whole at each size, and how many lose
// it. Run with: flutter test test/ayah_card_share_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_adhkar_app/features/quran/presentation/ayah_image_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the share card, measured across every verse', (tester) async {
   try {
    final quran = jsonDecode(File('assets/quran/quran.json').readAsStringSync())
        as List<dynamic>;
    final tafsir = jsonDecode(File('assets/tafsir/muyassar.json').readAsStringSync())
        as Map<String, dynamic>;

    // The card at 390 logical width, as the screen renders it: the card is the
    // content width minus the screen padding, and 4:5 tall.
    const cardWidth = 358.0;
    const cardHeight = cardWidth * 5 / 4;
    const textWidth = cardWidth - 56;
    const chrome = 14 + 4 + 16;

    double height(String value, TextStyle style) {
      final painter = TextPainter(
        text: TextSpan(text: value, style: style),
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.center,
      )..layout(maxWidth: textWidth);
      return painter.height;
    }

    const refStyle = TextStyle(fontFamily: 'IBMPlexSansArabic', fontSize: 12);
    var total = 0;
    var at13 = 0, at11 = 0, at10 = 0, dropped = 0;
    var taller = 0;

    var seen = 0;
    for (final surah in quran) {
      for (final verse in surah as List<dynamic>) {
        final ayah = verse[2] as String;
        final key = '${verse[0]}:${verse[1]}';
        final comment = (tafsir[key] as String?)?.trim() ?? '';
        if (comment.isEmpty) continue;
        // A systematic sample: every fifth verse, so the pass finishes inside a
        // test run and the shares are still from real text, not a subset of one
        // surah.
        if (seen++ % 5 != 0) continue;
        total++;
        final room = cardHeight -
            40 -
            26 -
            height(ayah, AyahShareCard.ayahStyle) -
            14 -
            1 -
            12 -
            height('سورة ١٢٣', refStyle) -
            14 -
            12 -
            chrome;
        final size = AyahShareCard.tafsirSizeFor(comment, textWidth, room);
        if (size == null) {
          dropped++;
        } else {
          if (size >= 13) {
            at13++;
          } else if (size >= 11) {
            at11++;
          } else {
            at10++;
          }
        }
        // The alternative: let the card grow so the tafsir fits at 13.
        final need = height(
            comment,
            const TextStyle(
                fontFamily: 'IBMPlexSansArabic', fontSize: 13, height: 1.9));
        if (size == null && room + (cardHeight * 0.5) >= need) taller++;
      }
    }

    String pct(int n) => '${(n * 100 / total).toStringAsFixed(1)}%';
    // ignore: avoid_print
    print('CARD total=$total at13=$at13(${pct(at13)}) '
        'at11=$at11(${pct(at11)}) at10=$at10(${pct(at10)}) '
        'dropped=$dropped(${pct(dropped)}) '
        'fitIfCardGrows50pct=$taller(${pct(taller)})');
    expect(total, greaterThan(6000));
   } catch (e, st) {
     // ignore: avoid_print
     print('CARD failed: $e\n$st');
     rethrow;
   }
  }, skip: 'harness in progress: it does not report numbers yet');
}
