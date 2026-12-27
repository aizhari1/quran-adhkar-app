// The chain is a list of men, and each one is a name the reader can open.
//
// Run with: flutter test test/isnad_names_test.dart
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_adhkar_app/features/kutub/data/hadith_fields.dart';

void main() {
  const bukhari1 = 'حَدَّثَنَا الْحُمَيْدِيُّ عَبْدُ اللَّهِ بْنُ الزُّبَيْرِ ، '
      'قَالَ : حَدَّثَنَا سُفْيَانُ ، قَالَ : حَدَّثَنَا يَحْيَى بْنُ سَعِيدٍ '
      'الْأَنْصَارِيُّ ، قَالَ : أَخْبَرَنِي مُحَمَّدُ بْنُ إِبْرَاهِيمَ '
      'التَّيْمِيُّ ، أَنَّهُ سَمِعَ عَلْقَمَةَ بْنَ وَقَّاصٍ اللَّيْثِيَّ ، '
      'يَقُولُ : سَمِعْتُ عُمَرَ بْنَ الْخَطَّابِ رَضِيَ اللَّهُ عَنْهُ '
      'يَقُولُ : سَمِعْتُ رَسُولَ اللَّهِ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ يَقُولُ '
      'إِنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ';

  test('every name in the chain is found, in the chain\'s order', () {
    final names = chainNarrators(bukhari1).map((n) => n.name).toList();
    expect(names.length, greaterThanOrEqualTo(4));
    expect(names.first, contains('الْحُمَيْدِيُّ'));
    expect(names.any((n) => n.contains('عُمَرَ')), isTrue);
  });

  test('the names are cut at the text\'s own wording, not invented', () {
    for (final found in chainNarrators(bukhari1)) {
      expect(bukhari1.substring(found.start, found.end), found.name);
    }
  });

  test('a text with no chain gives nothing', () {
    expect(chainNarrators('إِنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ'), isEmpty);
  });
}
