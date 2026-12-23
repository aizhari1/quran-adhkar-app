// A check on the six home-screen widgets, run here because an Android
// emulator is not available in this environment: Robolectric needs the Android
// SDK and a JDK 17 toolchain, neither of which exists on the build box.
//
// What this asserts for every provider, from the source itself:
//   • every view id it sets exists in its own layout,
//   • every drawable and layout it names exists in res/,
//   • it builds its RemoteViews through WidgetSafety, so a throw can never
//     reach the launcher as its "problem loading widget" card,
//   • it sets at least one click intent, so a tap does something.
//
// It cannot prove a layout inflates in the launcher. It does catch the class of
// mistake that produces a launcher error card with no explanation.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _providers = {
  'PrayerTimesWidgetProvider': 'prayer_times_widget',
  'DhikrRingWidgetProvider': 'dhikr_ring_widget',
  'DayWidgetProvider': 'day_widget',
  'WirdWidgetProvider': 'adhkar_widget',
  'AyahWidgetProvider': 'ayah_widget',
  'DhikrWidgetProvider': 'dhikr_widget',
};

const _kt = 'android/app/src/main/kotlin/com/example/quran_adhkar_app';
const _res = 'android/app/src/main/res';

String _read(String path) => File(path).readAsStringSync();

bool _drawableExists(String name) {
  final dirs = Directory(_res)
      .listSync()
      .whereType<Directory>()
      .where((d) => d.path.split(Platform.pathSeparator).last.startsWith('drawable'));
  for (final dir in dirs) {
    for (final ext in ['.png', '.xml', '.webp', '.jpg']) {
      if (File('${dir.path}/$name$ext').existsSync()) return true;
    }
  }
  return false;
}

void main() {
  for (final entry in _providers.entries) {
    final provider = entry.key;
    final layout = entry.value;

    test('$provider: every view it sets is in $layout', () {
      final source = _read('$_kt/$provider.kt');
      final layoutXml = _read('$_res/layout/$layout.xml');
      final set = RegExp(r'R\.id\.([A-Za-z0-9_]+)')
          .allMatches(source)
          .map((m) => m.group(1)!)
          .toSet();
      final declared = RegExp(r'@\+id/([A-Za-z0-9_]+)')
          .allMatches(layoutXml)
          .map((m) => m.group(1)!)
          .toSet();
      final missing = set.difference(declared);
      expect(missing, isEmpty,
          reason: '$provider sets ids its layout does not declare: $missing');
    });

    test('$provider: every resource it names is packaged', () {
      final source = _read('$_kt/$provider.kt');
      for (final m in RegExp(r'R\.drawable\.([A-Za-z0-9_]+)').allMatches(source)) {
        expect(_drawableExists(m.group(1)!), isTrue,
            reason: '$provider names R.drawable.${m.group(1)} and it is not in res/');
      }
      for (final m in RegExp(r'R\.layout\.([A-Za-z0-9_]+)').allMatches(source)) {
        expect(File('$_res/layout/${m.group(1)}.xml').existsSync(), isTrue,
            reason: '$provider names R.layout.${m.group(1)} and it is not in res/layout');
      }
    });

    test('$provider: built through WidgetSafety', () {
      final source = _read('$_kt/$provider.kt');
      expect(source.contains('WidgetSafety.update'), isTrue,
          reason: '$provider builds RemoteViews outside WidgetSafety, so a throw '
              'reaches the launcher as its error card');
    });

    test('$provider: a tap does something', () {
      final source = _read('$_kt/$provider.kt');
      expect(source.contains('setOnClickPendingIntent'), isTrue,
          reason: '$provider sets no click intent');
    });
  }

  test('every clickable view in a widget layout is wired to a handled action', () {
    for (final entry in _providers.entries) {
      final provider = entry.key;
      final layout = entry.value;
      final xml = _read('$_res/layout/$layout.xml');
      final source = _read('$_kt/$provider.kt');
      // Views that look like controls: ImageButton/Button tags, or anything
      // marked clickable.
      final clickable = <String>{};
      for (final m in RegExp(r'<(ImageButton|Button)[^>]*?android:id="@\+id/([A-Za-z0-9_]+)"',
              dotAll: true)
          .allMatches(xml)) {
        clickable.add(m.group(2)!);
      }
      for (final m in RegExp(
              r'android:id="@\+id/([A-Za-z0-9_]+)"[^>]*?android:clickable="true"',
              dotAll: true)
          .allMatches(xml)) {
        clickable.add(m.group(1)!);
      }
      for (final id in clickable) {
        expect(source.contains('R.id.$id'), isTrue,
            reason: '$provider never wires a click to $id, which the layout '
                'presents as a control');
      }
    }
  });

  test('every action a provider broadcasts is one it handles', () {
    for (final provider in _providers.keys) {
      final source = _read('$_kt/$provider.kt');
      final declared = RegExp(r'const val (ACTION_[A-Z_]+) =')
          .allMatches(source)
          .map((m) => m.group(1)!)
          .toSet();
      for (final action in declared) {
        expect(
            source.contains('$action ->') ||
                source.contains('== $action') ||
                source.contains('$action =='),
            isTrue,
            reason: '$provider declares $action but its onReceive does not '
                'handle it, so the tap would no-op');
      }
    }
  });

  test('no widget layout uses a view RemoteViews cannot inflate', () {
    for (final layout in _providers.values) {
      final xml = _read('$_res/layout/$layout.xml');
      expect(RegExp(r'<View[\s/>]').hasMatch(xml), isFalse,
          reason: '$layout uses a plain <View>, which RemoteViews cannot inflate; '
              'the launcher shows its error card instead of the widget');
    }
  });

  test('every provider can draw a card with nothing stored', () {
    for (final provider in _providers.keys) {
      final source = _read('$_kt/$provider.kt');
      expect(
          source.contains('fallbackBuilder') || source.contains('fallbackText'),
          isTrue,
          reason: '$provider has no data-free card, so a fresh install can show '
              'the safety card instead of the widget');
    }
  });

  test('the dhikr counter counts with nothing stored', () {
    final source = _read('$_kt/DhikrWidgetProvider.kt');
    expect(source.contains('ACTION_COUNT ->'), isTrue);
    // A fresh install has no target; the tap must still count.
    expect(source.contains('target = 100'), isTrue,
        reason: 'the counter no-ops when no target is stored');
    expect(source.contains('putInt(KEY_COUNT, count + 1)'), isTrue);
    expect(source.contains('refreshAll(context)'), isTrue);
  });

  test('the ayah arrows are wired to a receiver that handles them', () {
    final source = _read('$_kt/AyahWidgetProvider.kt');
    // Each arrow carries a click intent...
    expect(source.contains('R.id.ayahnext'), isTrue);
    expect(source.contains('R.id.ayahprev'), isTrue);
    // ...whose actions the provider itself handles...
    expect(source.contains('ACTION_NEXT ->'), isTrue);
    expect(source.contains('ACTION_PREV ->'), isTrue);
    // ...and the handler redraws the widget.
    expect(source.contains('refreshAll(context)'), isTrue);
    // A pool of one makes the arrows a no-op, so the queue is topped up.
    expect(source.contains('ensurePool'), isTrue);
    // The receiver is declared, exported, in the manifest.
    final manifest = _read('android/app/src/main/AndroidManifest.xml');
    expect(manifest.contains('AyahWidgetProvider'), isTrue);
    expect(manifest.contains('android.appwidget.action.APPWIDGET_UPDATE'), isTrue);
  });

  test('the safety card itself opens the app', () {
    final source = _read('$_kt/WidgetSafety.kt');
    expect(source.contains('setOnClickPendingIntent'), isTrue);
    expect(source.contains('MainActivity::class.java'), isTrue);
  });

  test('every provider is refreshed when the app starts', () {
    final refresh = _read('$_kt/WidgetRefresh.kt');
    for (final provider in _providers.keys) {
      expect(refresh.contains('$provider::class.java'), isTrue,
          reason: 'WidgetRefresh does not ask $provider to redraw');
    }
    expect(_read('$_kt/MainActivity.kt').contains('WidgetRefresh.all(this)'), isTrue);
  });
}
