import 'dart:ui';
import 'package:flutter/material.dart';
import '../../features/quran/presentation/search_and_marks.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/home/presentation/home_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/quran/presentation/quran_library_screen.dart';
import '../../features/quran/mushaf/presentation/mushaf_reader_screen.dart';
import '../../features/adhkar/presentation/adhkar_screen.dart';
import '../../features/tasbeeh/presentation/tasbeeh_screen.dart';
import '../../features/prayer_times/presentation/prayer_times_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/quran/khatma/presentation/khatma_screen.dart';
import '../../features/quran/reciters/presentation/reciters_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

final goRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/home',
    debugLogDiagnostics: true,
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) => MainShell(child: child),
        routes: [
          GoRoute(
            path: '/home',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: HomeScreen(),
            ),
          ),
          GoRoute(
            path: '/quran',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: QuranLibraryScreen(),
            ),
            routes: [
              GoRoute(
                path: 'mushaf',
                builder: (context, state) {
                  final page = int.tryParse(state.uri.queryParameters['page'] ?? '1') ?? 1;
                  return MushafReaderScreen(initialPage: page);
                },
              ),
              GoRoute(
                path: 'bookmarks',
                builder: (context, state) => const BookmarksScreen(),
              ),
              GoRoute(
                path: 'khatma',
                builder: (context, state) => const KhatmaScreen(),
              ),
              GoRoute(
                path: 'reciters',
                builder: (context, state) => const RecitersScreen(),
              ),
            ],
          ),
          GoRoute(
            path: '/adhkar',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: AdhkarScreen(),
            ),
          ),
          GoRoute(
            path: '/tasbeeh',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: TasbeehScreen(),
            ),
          ),
          GoRoute(
            path: '/prayer',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: PrayerTimesScreen(),
            ),
          ),
          GoRoute(
            path: '/settings',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: SettingsScreen(),
            ),
          ),
        ],
      ),
    ],
  );
});

class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: const _AppBottomNav(),
    );
  }
}

class _AppBottomNav extends ConsumerWidget {
  const _AppBottomNav();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).uri.toString();
    int index = 0;
    if (location.startsWith('/quran')) index = 1;
    else if (location.startsWith('/adhkar')) index = 2;
    else if (location.startsWith('/tasbeeh')) index = 3;
    else if (location.startsWith('/prayer')) index = 4;

    const items = [
      ('/home', Icons.home_rounded, 'الرئيسية'),
      ('/quran', Icons.menu_book_rounded, 'القرآن'),
      ('/adhkar', Icons.auto_awesome, 'الأذكار'),
      ('/tasbeeh', Icons.fingerprint, 'التسبيح'),
      ('/prayer', Icons.mosque, 'الصلاة'),
    ];
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            height: 68,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0x1FFFFFFF),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: const Color(0x66C5A46D)),
            ),
            child: Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => context.go(items[i].$1),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(26),
                          gradient: i == index
                              ? const LinearGradient(colors: [
                                  Color(0xFFE3CC98),
                                  Color(0xFFB8934F),
                                ])
                              : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(items[i].$2,
                                size: 22,
                                color: i == index
                                    ? const Color(0xFF0A1F1A)
                                    : const Color(0xFFB9C9C1)),
                            Text(items[i].$3,
                                style: TextStyle(
                                    fontSize: 11,
                                    color: i == index
                                        ? const Color(0xFF0A1F1A)
                                        : const Color(0xFFB9C9C1))),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
