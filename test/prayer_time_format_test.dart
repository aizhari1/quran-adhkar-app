// The prayer times are printed in 12-hour form with a ص/م suffix, on the card,
// on the prayer screen and in the widget. These are the boundaries that break
// such a formatter: midnight, noon, one minute past each, and 13:00 — which
// must read ١:٠٠ م, never ١٣:٠٠ م.
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_adhkar_app/core/format/arabic_numbers.dart';

void main() {
  String at(int hour, int minute) =>
      formatTimeArabic(DateTime(2026, 12, 23, hour, minute));

  test('midnight is twelve, in the morning', () {
    expect(at(0, 0), contains('١٢:٠٠'));
    expect(at(0, 0), endsWith('ص\u2069'));
    expect(at(0, 30), contains('١٢:٣٠'));
  });

  test('one in the morning', () {
    expect(at(1, 5), contains('١:٠٥'));
    expect(at(1, 5), endsWith('ص\u2069'));
  });

  test('noon is twelve, in the afternoon', () {
    expect(at(12, 0), contains('١٢:٠٠'));
    expect(at(12, 0), endsWith('م\u2069'));
  });

  test('one in the afternoon is ١ not ١٣', () {
    expect(at(13, 4), contains('١:٠٤'));
    expect(at(13, 4), isNot(contains('١٣')));
    expect(at(13, 4), endsWith('م\u2069'));
  });

  test('eleven at night', () {
    expect(at(23, 50), contains('١١:٥٠'));
    expect(at(23, 50), endsWith('م\u2069'));
  });

  test('a whole day of times never shows 13 through 23', () {
    for (var h = 0; h < 24; h++) {
      final text = at(h, 7);
      for (final bad in ['١٣', '١٤', '١٥', '١٦', '١٧', '١٨', '١٩', '٢٠', '٢١', '٢٢', '٢٣']) {
        expect(text, isNot(contains(bad)),
            reason: 'hour $h printed $text, which carries a 24-hour value');
      }
    }
  });

  test('a single-digit minute pads, so 12:05 never reads as 12:5', () {
    expect(formatTimeArabic(DateTime(2026, 12, 19, 12, 5)),
        contains('٠٥'));
    expect(formatTimeArabic(DateTime(2026, 12, 19, 5, 9)), contains('٠٩'));
    expect(formatTimeArabic(DateTime(2026, 12, 19, 17, 12)),
        contains('١٢'));
  });
}
