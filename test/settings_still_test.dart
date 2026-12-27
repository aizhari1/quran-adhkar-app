// The settings page, top to bottom, in three frames: what a reader sees when he
// opens it, the notifications block, and the end of the page. The duplication
// he reported lives on this scroll, so the whole scroll is what gets shot.
//
// Run with: flutter test --update-goldens test/settings_still_test.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:quran_adhkar_app/core/theme/app_theme.dart';
import 'package:quran_adhkar_app/core/theme/islamic_background.dart';
import 'package:quran_adhkar_app/features/settings/presentation/settings_screen.dart';

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    loader.addFont(Future.value(
        ByteData.view(Uint8List.fromList(File(path).readAsBytesSync()).buffer)));
  }
  await loader.load();
}

Future<void> _loadFonts() async {
  await _loadFont('ScheherazadeNew', ['assets/fonts/ScheherazadeNew-Regular.ttf']);
  await _loadFont('Amiri', ['assets/fonts/Amiri-Regular.ttf']);
  await _loadFont('UthmanicHafs', ['assets/fonts/UthmanicHafs.ttf']);
  await _loadFont('IBMPlexSansArabic', [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
  ]);
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) {
    final icons = File(
        '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) await _loadFont('MaterialIcons', [icons.path]);
  }
}

void main() {
  setUpAll(_loadFonts);

  // The page asks the notification plugin what is armed, and a test has no
  // phone: every channel it reaches answers with nothing rather than throwing
  // and leaving the still half built.
  setUp(() {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final channel in [
      'dexterous.com/flutter/local_notifications',
      'flutter_timezone',
      'athkar/overlay',
      'athkar/tajweed',
    ]) {
      messenger.setMockMethodCallHandler(MethodChannel(channel), (call) async {
        // initialize() wants a bool, pending asks want a list, everything else
        // is happy with nothing.
        if (call.method == 'initialize') return true;
        if (call.method == 'pendingNotificationRequests') return <Object?>[];
        return null;
      });
    }
  });

  testWidgets('the settings page, in three frames', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(ProviderScope(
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
        home: const SettingsScreen(),
      ),
    ));
    for (var round = 0; round < 4; round++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 400));
      });
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
    }
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/settings_top_390.png'));

    final scroll = find.byType(ListView).first;
    for (final (index, name) in [
      (1, 'settings_notifications_390.png'),
      (2, 'settings_end_390.png'),
    ]) {
      await tester.drag(scroll, const Offset(0, -1400));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 120));
      }
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/$name'));
    }
  });
}
