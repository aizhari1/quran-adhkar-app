// Renders the seasonal switch in both states so the row can be looked at
// without a device, and checks the caption says what is actually happening.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_adhkar_app/core/theme/app_theme.dart';
import 'package:quran_adhkar_app/features/settings/presentation/seasonal_theming_tile.dart';

Future<void> _font(String family, String path) async {
  final loader = FontLoader(family);
  loader.addFont(Future.value(
      ByteData.view(Uint8List.fromList(File(path).readAsBytesSync()).buffer)));
  await loader.load();
}

Widget _wrap(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: Padding(padding: const EdgeInsets.all(12), child: child)),
      ),
    );

void main() {
  setUpAll(() async {
    await _font('IBMPlexSansArabic', 'assets/fonts/IBMPlexSansArabic-Regular.ttf');
    await _font('IBMPlexSansArabic-Medium', 'assets/fonts/IBMPlexSansArabic-Medium.ttf');
    await _font('Amiri', 'assets/fonts/Amiri-Regular.ttf');
  });

  testWidgets('the switch on and off, during Ramadan', (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 200 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final ramadan = DateTime(2026, 2, 20);

    await tester.pumpWidget(_wrap(SeasonalThemingTile(
        value: true, onChanged: (_) {}, today: ramadan)));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }
    expect(find.textContaining('شغّال دلوقتي'), findsOneWidget);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/settings_season_on.png'));

    await tester.pumpWidget(_wrap(SeasonalThemingTile(
        value: false, onChanged: (_) {}, today: ramadan)));
    // The switch animates to its new position; a single frame would photograph
    // it mid-travel and the two states would look the same.
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }
    expect(find.textContaining('مقفول'), findsOneWidget);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/settings_season_off.png'));
  });

  testWidgets('on with nothing on says so', (tester) async {
    await tester.pumpWidget(_wrap(SeasonalThemingTile(
        value: true, onChanged: (_) {}, today: DateTime(2026, 9, 15))));
    await tester.pump();
    expect(find.textContaining('مفيش مناسبة'), findsOneWidget);
  });
}
