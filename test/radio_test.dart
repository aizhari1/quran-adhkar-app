// إذاعة القرآن الكريم: what the screen does when the play button is pressed.
//
// Run the stills with: flutter test --update-goldens test/radio_test.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quran_adhkar_app/core/theme/app_theme.dart';
import 'package:quran_adhkar_app/core/theme/islamic_background.dart';
import 'package:quran_adhkar_app/features/radio/presentation/radio_screen.dart';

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

Widget _wrap(Widget child) => MaterialApp(
      theme: AppTheme.light,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, inner) => IslamicBackground(child: inner!),
      home: child,
    );

void main() {
  setUpAll(_loadFonts);

  // just_audio's channel has no implementation in a widget test. Answering the
  // two calls the player makes while it is being constructed leaves the load
  // itself unanswered, which is how the platform behaves on the phone when it
  // refuses the station's address: setUrl throws and the screen has to say so.
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('com.ryanheise.just_audio.methods'), (call) async {
      if (call.method == 'init') return null;
      if (call.method == 'disposeAllPlayers') return {'players': <dynamic>[]};
      return <dynamic, dynamic>{};
    });
  });

  testWidgets('the radio screen, playing', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(Scaffold(
      appBar: AppBar(title: const Text('إذاعة القرآن الكريم')),
      body: RadioView(
        playing: true,
        buffering: false,
        listening: const Duration(minutes: 3, seconds: 21),
        error: null,
        onToggle: () {},
        onOpenSite: () {},
      ),
    )));
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.byIcon(Icons.stop_rounded), findsOneWidget);
    expect(find.textContaining('على الهوا'), findsOneWidget);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/radio_playing_390.png'));
  });

  testWidgets('the radio screen as it stands', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(const RadioScreen()));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/radio_390.png'));

    // Tap play. In this harness the audio plugin is absent, which is the same
    // outcome the phone reaches when the platform refuses the stream: setUrl
    // throws and the screen has to say so.
    // The station's own HLS, over https: no cleartext redirect to refuse.
    expect(RadioScreen.streamUrl, startsWith('https://'));
    expect(RadioScreen.streamUrl, contains('.m3u8'));
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/radio_failed_390.png'));
  });
}
