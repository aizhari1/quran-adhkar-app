/// Where the app opens when something outside it starts it.
///
/// A notification tap, a full-screen intent, the unlock card and a home-screen
/// widget all hand the app a route string. Any of them can hand over an empty
/// string, a bare "/" or a string that is not a route at all — a payload from
/// an older build, or a reminder that never had a target. GoRouter turns that
/// into "Page Not Found", which is what he saw.
///
/// So a route from outside is checked before it is used, and anything that is
/// not a real in-app location becomes home. The app can then only open on a
/// screen it has.
library;

/// The route the app should open on, given whatever it was handed.
String resolveLaunchRoute(String? raw) {
  if (raw == null) return homeRoute;
  final route = raw.trim();
  if (route.isEmpty) return homeRoute;
  // "/" is the root of nothing: every screen in this app has a name.
  if (route == '/') return homeRoute;
  if (!route.startsWith('/')) return homeRoute;
  // A path that is only slashes or punctuation cannot be a route either.
  if (!RegExp(r'^/[A-Za-z]').hasMatch(route)) return homeRoute;
  return route;
}

const String homeRoute = '/home';
