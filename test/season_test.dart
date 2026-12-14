// The season must switch on and off where the Umm al-Qura calendar says, not a
// day either side. These dates are the published Umm al-Qura dates for 1447,
// cross-checked against aladhan.com and, for Ramadan, against islamicdates.org
// and a Muhammadiyah report.
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_adhkar_app/core/seasonal/season.dart';

void main() {
  SeasonKind? kindOn(DateTime d) => seasonFor(d)?.kind;

  test('Ramadan 1447 starts on 18 February 2026 and not a day early', () {
    expect(kindOn(DateTime(2026, 2, 17)), isNull, reason: '29 Sha\'ban');
    expect(kindOn(DateTime(2026, 2, 18)), SeasonKind.ramadan);
    expect(kindOn(DateTime(2026, 3, 19)), SeasonKind.ramadan, reason: 'last day');
  });

  test('Eid al-Fitr 1447 is 20 March 2026 and is one day only', () {
    expect(kindOn(DateTime(2026, 3, 19)), SeasonKind.ramadan);
    expect(kindOn(DateTime(2026, 3, 20)), SeasonKind.eidFitr);
    expect(kindOn(DateTime(2026, 3, 21)), isNull, reason: '2 Shawwal');
  });

  test('Dhul-Hijjah 1447: the ten days, Arafah, then Eid al-Adha', () {
    expect(kindOn(DateTime(2026, 5, 17)), isNull, reason: 'end of Dhul-Qi\'dah');
    expect(kindOn(DateTime(2026, 5, 18)), SeasonKind.dhulHijjah, reason: '1 Dhul-Hijjah');
    expect(kindOn(DateTime(2026, 5, 26)), SeasonKind.arafah, reason: '9 Dhul-Hijjah');
    expect(kindOn(DateTime(2026, 5, 27)), SeasonKind.eidAdha, reason: '10 Dhul-Hijjah');
    expect(kindOn(DateTime(2026, 5, 28)), isNull, reason: '11 Dhul-Hijjah');
  });

  test('Ashura 1447 is 5 July 2025, with Tasu\'a the day before', () {
    expect(kindOn(DateTime(2025, 7, 4)), SeasonKind.ashura, reason: '9 Muharram');
    expect(kindOn(DateTime(2025, 7, 5)), SeasonKind.ashura, reason: '10 Muharram');
    expect(kindOn(DateTime(2025, 7, 6)), isNull, reason: '11 Muharram');
  });

  test('the Hijri new year is the first of Muharram, one day only', () {
    expect(kindOn(DateTime(2025, 6, 26)), SeasonKind.newYear, reason: '1 Muharram 1447');
    expect(kindOn(DateTime(2025, 6, 27)), isNull, reason: '2 Muharram');
  });

  test('an ordinary day wears no season at all', () {
    expect(kindOn(DateTime(2026, 9, 15)), isNull);
    expect(seasonFor(DateTime(2026, 9, 15)), isNull);
  });
}
