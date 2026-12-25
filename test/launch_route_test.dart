// What the app opens on when something outside it starts it: a notification
// tap, a full-screen intent, the unlock card, a home-screen widget.
//
// He hit "Page Not Found — GoException: no routes for location /" from a
// notification tap. These tests feed every entry the app can receive through
// the same check the router uses, and check that the intended routes exist in
// the router's own table.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran_adhkar_app/core/routing/launch_route.dart';

void main() {
  test('a missing payload opens home', () {
    expect(resolveLaunchRoute(null), '/home');
  });

  test('an empty payload opens home', () {
    expect(resolveLaunchRoute(''), '/home');
    expect(resolveLaunchRoute('   '), '/home');
  });

  test('a bare slash opens home instead of a page that does not exist', () {
    expect(resolveLaunchRoute('/'), '/home');
    expect(resolveLaunchRoute('//'), '/home');
  });

  test('a payload with no leading slash opens home', () {
    expect(resolveLaunchRoute('adhkar'), '/home');
    expect(resolveLaunchRoute('home'), '/home');
  });

  test('real in-app routes are kept as they are', () {
    for (final route in [
      '/home',
      '/adhkar/item/3',
      '/quran/khatma',
      '/ayah?surah=2&ayah=255',
      '/adhan',
      '/settings',
      '/recitation?surah=1',
      '/grants',
    ]) {
      expect(resolveLaunchRoute(route), route);
    }
  });

  test('every route the notification code sends exists in the router', () {
    final router = File('lib/core/routing/app_router.dart').readAsStringSync();
    final notifications =
        File('lib/core/notifications/notification_service.dart')
            .readAsStringSync();
    // The literal payloads the app schedules.
    for (final target in ['/adhkar/item/', '/quran/khatma']) {
      expect(notifications.contains(target), isTrue,
          reason: 'the notification code should still send $target');
    }
    // And the screens those payloads land on are registered.
    expect(router.contains("path: '/adhkar/item/:id'"), isTrue,
        reason: 'the adhkar item route must exist');
    // The khatma screen is nested under /quran, so its path is 'khatma'.
    expect(router.contains("path: 'khatma'"), isTrue,
        reason: 'the khatma route must exist under /quran');
    expect(router.contains("path: '/home'"), isTrue);
  });
}
