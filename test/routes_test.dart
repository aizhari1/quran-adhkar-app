// Two things that go wrong silently and are only noticed on a phone:
//
// 1. The router declares the same path twice. go_router keeps the first and
//    drops the rest, so the second screen, with its extra arguments, is simply
//    never reachable, and nothing in the build complains.
// 2. A notification or a home-screen widget carries a route the router never
//    declared. The tap opens the app and lands nowhere.
//
// Both are checked here against the router's own source, so the answer is about
// the code that ships, not a copy of it.
//
// Run with: flutter test test/routes_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _routerSource = 'lib/core/routing/app_router.dart';

/// Files that send the app somewhere from outside a tap inside the app.
const _senders = [
  'lib/core/notifications/notification_service.dart',
  'lib/features/wird/data/wird_store.dart',
  'lib/features/kids/presentation/kids_screen.dart',
];

/// The Android side opens the app on a route too: a widget tap, an overlay, a
/// prayer reminder. Those literals are checked against the same router, since a
/// route that only exists in Kotlin lands the user on Home with no explanation.
const _kotlinDir = 'android/app/src/main/kotlin/com/example/quran_adhkar_app';

List<String> _declaredPaths() {
  final source = File(_routerSource).readAsStringSync();
  return RegExp(r"path: '([^']+)'")
      .allMatches(source)
      .map((m) => m.group(1)!)
      .toList();
}

/// A declared path matches a location when every segment is either equal or a
/// `:param`. The query string plays no part in matching.
bool _matches(String declared, String location) {
  final have = location.split('?').first.split('/');
  // A child route is declared relative to its parent ('khatma' under '/quran'),
  // so a declared path without a leading slash is matched against the tail of
  // the location.
  if (!declared.startsWith('/')) {
    final want = declared.split('/');
    if (want.length > have.length) return false;
    final tail = have.sublist(have.length - want.length);
    for (var i = 0; i < want.length; i++) {
      if (want[i].startsWith(':')) continue;
      if (want[i] != tail[i]) return false;
    }
    return true;
  }
  final want = declared.split('/');
  if (want.length != have.length) return false;
  for (var i = 0; i < want.length; i++) {
    if (want[i].startsWith(':')) continue;
    if (want[i] != have[i]) return false;
  }
  return true;
}

/// Every string literal in a sender file that looks like an app route, with its
/// interpolations reduced to a plain value so it can be matched.
Iterable<String> _routesIn(String path) {
  final source = File(path).readAsStringSync();
  return RegExp(r"'/[^']*'")
      .allMatches(source)
      .map((m) => m.group(0)!.substring(1, m.group(0)!.length - 1))
      .map((route) => route
          .replaceAll(RegExp(r'\$\{[^}]*\}'), 'x')
          .replaceAll(RegExp(r'\$[A-Za-z_][A-Za-z0-9_]*'), 'x'))
      .where((route) => route.length > 1);
}

void main() {
  test('the router declares no path twice', () {
    final paths = _declaredPaths();
    expect(paths, isNotEmpty);
    final seen = <String>{};
    final duplicates = <String>{};
    for (final path in paths) {
      if (!seen.add(path)) duplicates.add(path);
    }
    expect(duplicates, isEmpty,
        reason: 'go_router keeps the first declaration and drops the rest, so a '
            'duplicated path hides a screen');
  });

  test('every route a notification or a widget can send the app to exists', () {
    final declared = _declaredPaths();
    final missing = <String>[];
    for (final file in _senders) {
      for (final route in _routesIn(file)) {
        if (!declared.any((d) => _matches(d, route))) {
          missing.add('$route  (from $file)');
        }
      }
    }
    expect(missing, isEmpty,
        reason: 'these locations are sent from outside the app but no route '
            'declares them');
  });

  test('every route the Android side opens exists in the router', () {
    final declared = _declaredPaths();
    final missing = <String>[];
    for (final file in Directory(_kotlinDir)
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.kt'))) {
      final source = file.readAsStringSync();
      // Uri.parse("/prayer") and putExtra("route", "/prayer") are the two ways
      // a route travels from Kotlin into the app.
      final literals = <String>[
        ...RegExp(r'Uri\.parse\("(/[^"]*)"\)')
            .allMatches(source)
            .map((m) => m.group(1)!),
        ...RegExp(r'putExtra\("route",\s*"(/[^"]*)"\)')
            .allMatches(source)
            .map((m) => m.group(1)!),
      ];
      for (final route in literals) {
        // Interpolated routes ("$it&play=1") are the ayah screen plus a
        // parameter, which the /ayah route already covers.
        if (route.contains(r'$')) continue;
        if (!declared.any((d) => _matches(d, route))) {
          missing.add('$route  (from ${file.path.split('/').last})');
        }
      }
    }
    expect(missing, isEmpty,
        reason: 'these routes are opened from Android but no route declares them');
  });

  test('the widget and notification entry points resolve', () {
    final declared = _declaredPaths();
    const entryPoints = [
      '/home',
      '/ayah?surah=20&ayah=114',
      '/ayah?surah=20&ayah=114&play=1',
      '/ayah?surah=20&ayah=114&tafsir=1',
      '/adhkar?set=morning',
      '/adhkar/item/7',
      '/mushaf?page=3',
      '/mushaf?page=3&khatma=k1',
      '/dhikr',
      '/tasbeeh',
    ];
    for (final point in entryPoints) {
      expect(declared.any((d) => _matches(d, point)), isTrue,
          reason: '$point is opened from outside the app but nothing declares it');
    }
  });
}
