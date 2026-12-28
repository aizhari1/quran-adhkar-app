import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MethodChannel, SystemNavigator;
import '../../features/widgets/widgets_screen.dart';
import '../../features/quran/presentation/ayah_screen.dart';
import '../../features/adhan/presentation/adhan_screen.dart';
import '../../features/adhkar/data/adhan_dua.dart';
import '../../features/settings/presentation/about_screen.dart';
import '../../features/settings/presentation/adhan_voices_screen.dart';
import '../../features/settings/presentation/oppo_permissions_screen.dart';
import '../../features/settings/presentation/adhan_screen_preview.dart';
import '../../features/progress/presentation/streak_screen.dart';
import '../../features/adhkar/presentation/adhkar_search_screen.dart';
import '../../features/quran/presentation/ayah_image_screen.dart';
import '../../features/quran/presentation/quran_search_screen.dart';
import '../../features/settings/presentation/overlay_preview_screen.dart';
import '../../features/settings/presentation/widget_preview_screen.dart';
import '../../features/quran/presentation/search_and_marks.dart';
import 'package:go_router/go_router.dart';

import 'launch_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/expressive.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_typography.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/sections/presentation/sections_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/quran/presentation/quran_library_screen.dart';
import '../../features/quran/mushaf/presentation/mushaf_pages_screen.dart';
import '../../features/qibla/data/compass.dart';
import '../../features/qibla/presentation/place_picker.dart';
import '../../features/dhikr/presentation/dhikr_screen.dart';
import '../../features/radio/presentation/radio_screen.dart';
import '../../features/asma/presentation/asma_screen.dart';
import '../../features/qasas/presentation/qasas_anbiya_screen.dart';
import '../../features/qasas/presentation/qasas_screen.dart';
import '../../features/qasas/presentation/qasas_surah_screen.dart';
import '../../features/seerah/presentation/seerah_book_screen.dart';
import '../../features/seerah/presentation/seerah_narration_screen.dart';
import '../../features/seerah/presentation/seerah_screen.dart';
import '../../features/city_prayers/presentation/city_prayers_screen.dart';
import '../../features/hadith/presentation/hadith_screen.dart';
import '../../features/content_filter/presentation/content_filter_screen.dart';
import '../../features/hijri/presentation/hijri_calendar_screen.dart';
import '../../features/screen_cover/presentation/cover_preview_screen.dart';
import '../../features/hadith/presentation/hadith_detail_screen.dart';
import '../../features/audio/presentation/audio_library_screen.dart';
import '../../features/audio/presentation/reciter_audio_screen.dart';
import '../../features/kutub/presentation/kutub_screen.dart';
import '../../features/kutub/presentation/kutub_book_screen.dart';
import '../../features/kutub/presentation/kutub_hadith_screen.dart';
import '../../features/kutub/presentation/narrator_screen.dart';
import '../../features/kids/presentation/kids_screen.dart';
import '../../features/kids/presentation/kids_stories_screen.dart';
import '../../features/kids/presentation/kids_surahs_screen.dart';
import '../../features/kids/presentation/kids_story_screen.dart';
import '../../features/qibla/presentation/qibla_screen.dart';
import '../../features/adhkar/presentation/adhkar_screen.dart';
import '../../features/tasbeeh/presentation/tasbeeh_screen.dart';
import '../../features/prayer_times/presentation/prayer_times_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/quran/khatma/presentation/khatma_screen.dart';
import '../../features/quran/reciters/presentation/reciter_player_screen.dart';
import '../../features/quran/reciters/presentation/reciter_surahs_screen.dart';
import '../../features/quran/reciters/presentation/reciters_screen.dart';
import '../../core/theme/glass.dart';
import '../../features/recitation/presentation/self_recite_screen.dart';
import '../../features/settings/presentation/grants_screen.dart';
import '../../features/imsakiyya/presentation/imsakiyya_screen.dart';

/// Screens in the shell cross-fade instead of snapping, so moving between
/// tabs reads as one app rather than five pages.
Page<void> _fadePage(Widget child, GoRouterState state) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 240),
    reverseTransitionDuration: const Duration(milliseconds: 180),
    transitionsBuilder: (context, animation, secondary, child) {
      final curved =
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.015),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}


/// Stops the adhan that the native service is playing, and takes its
/// notification with it. Nothing else in Dart knows how to stop it.
Future<void> _stopAdhanAudio() async {
  try {
    await const MethodChannel('athkar/overlay').invokeMethod('stopAdhan');
  } catch (_) {
    // A platform without the channel (tests, desktop) simply has no audio.
  }
}

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

final notificationLaunchRouteProvider = Provider<String?>((ref) => null);

/// The one router, reachable from outside the widget tree so a tap that starts
/// in Android (a widget or an unlock card) can open a route inside the app.
GoRouter? rootRouter;

final goRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation:
        resolveLaunchRoute(ref.read(notificationLaunchRouteProvider)),
    debugLogDiagnostics: true,
    // Last line of defence: if any location ever fails to match, the app opens
    // on home instead of the framework's "Page Not Found".
    errorBuilder: (context, state) => const HomeScreen(),
    routes: [
      // The mushaf sits outside the shell on purpose: a printed page needs the
      // full height of the screen for its fifteen lines, so it reads without the
      // bottom bar under it.
      GoRoute(
        path: '/overlaypreview',
        builder: (context, state) =>
            OverlayPreviewScreen(adhan: state.uri.queryParameters['v'] == 'adhan'),
      ),
      GoRoute(
        path: '/imsakiyya',
        builder: (context, state) => const ImsakiyyaScreen(),
      ),
      GoRoute(
        path: '/widgets',
        builder: (context, state) => const WidgetsScreen(),
      ),
      GoRoute(
        path: '/grants',
        builder: (context, state) => const GrantsScreen(),
      ),
      GoRoute(
        path: '/recitation',
        builder: (context, state) => SelfReciteScreen(
          surah: int.tryParse(state.uri.queryParameters['surah'] ?? '1') ?? 1,
          surahName: state.uri.queryParameters['name'],
        ),
      ),
      GoRoute(
        path: '/quransearch',
        builder: (context, state) => const QuranSearchScreen(),
      ),
      GoRoute(
        path: '/ayahimage',
        builder: (context, state) => const AyahImageScreen(),
      ),
      GoRoute(
        path: '/adhkar/item/:id',
        builder: (context, state) => AdhkarItemScreen(
          itemId: int.tryParse(state.pathParameters['id'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/adhkarsearch',
        builder: (context, state) => const AdhkarSearchScreen(),
      ),
      GoRoute(
        path: '/coverpreview',
        builder: (context, state) => const CoverPreviewScreen(),
      ),
      GoRoute(
        path: '/contentfilter',
        builder: (context, state) => const ContentFilterScreen(),
      ),
      GoRoute(
        path: '/streak',
        builder: (context, state) => const StreakScreen(),
      ),
      GoRoute(
        path: '/hijri',
        builder: (context, state) => const HijriCalendarScreen(),
      ),
      GoRoute(
        path: '/adhanscreenpreview',
        builder: (context, state) => const AdhanScreenPreview(),
      ),
      GoRoute(
        path: '/adhanvoices',
        builder: (context, state) => const AdhanVoicesScreen(),
      ),
      GoRoute(
        path: '/oppopermissions',
        builder: (context, state) => const OppoPermissionsScreen(),
      ),
      GoRoute(
        path: '/about',
        builder: (context, state) => const AboutScreen(),
      ),
      // شاشة الأذان: a full-screen route of its own, because the full-screen
      // intent and the unlocked-without-overlay path both land on it.
      GoRoute(
        path: '/adhan',
        builder: (context, state) {
          final q = state.uri.queryParameters;
          final at = DateTime.fromMillisecondsSinceEpoch(
              int.tryParse(q['at'] ?? '') ?? DateTime.now().millisecondsSinceEpoch);
          final elapsed = int.tryParse(q['elapsed'] ?? '') ?? 0;
          final total = int.tryParse(q['total'] ?? '') ?? 192;
          return FutureBuilder<String?>(
            future: postAdhanDua(),
            builder: (context, snapshot) => AdhanScreen(
              prayer: q['label'] ?? 'الصلاة',
              at: at,
              place: q['place'] ?? '',
              reciter: q['reciter'],
              hijriDate: AdhanScreen.hijriFor(DateTime.now()),
              elapsed: Duration(seconds: elapsed),
              total: Duration(seconds: total),
              dua: snapshot.data,
              // The two buttons on the adhan screen did nothing when the route
              // was opened by a notification: the defaults were an empty stop
              // and a pop that had nothing to pop. Both now reach the native
              // service that owns the audio and its notification.
              onStop: _stopAdhanAudio,
              onHide: () {
                _stopAdhanAudio();
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/home');
                }
              },
            ),
          );
        },
      ),
      GoRoute(
        path: '/ayah',
        builder: (context, state) => AyahScreen(
          surah: int.tryParse(state.uri.queryParameters['surah'] ?? ''),
          ayah: int.tryParse(state.uri.queryParameters['ayah'] ?? ''),
          autoplay: state.uri.queryParameters['play'] == '1',
          openTafsir: state.uri.queryParameters['tafsir'] == '1',
        ),
      ),
      GoRoute(
        path: '/prayerwidgetpreview',
        builder: (context, state) => const PrayerWidgetPreviewScreen(),
      ),
      GoRoute(
        path: '/widgetpreview',
        builder: (context, state) => const WidgetPreviewScreen(),
      ),
      // The mushaf sits outside the shell on purpose: a printed page needs the
      // full height of the screen for its fifteen lines, so it reads without the
      // bottom bar under it.
      // The printed Madinah page: the plate itself, in the app's own frame.
      // Page audio, the bookmark, the last page and the khatma bar came across
      // from the text reader, which stays reachable from this screen's menu.
      GoRoute(
        path: '/mushaf',
        builder: (context, state) {
          final query = state.uri.queryParameters;
          return MushafPagesScreen(
              key: ValueKey(state.uri),
              initialPage: int.tryParse(query['page'] ?? '1') ?? 1,
              khatmaId: query['khatma']);
        },
      ),
      // Kept so an old link or a shortcut still lands on the page reader.
      GoRoute(
        path: '/mushafpages',
        builder: (context, state) => MushafPagesScreen(
          initialPage:
              int.tryParse(state.uri.queryParameters['page'] ?? '1') ?? 1,
        ),
      ),
      GoRoute(
        path: '/dhikr',
        builder: (context, state) => const DhikrScreen(),
      ),
      GoRoute(
        path: '/radio',
        builder: (context, state) => const RadioScreen(),
      ),
      GoRoute(
        path: '/qibla',
        builder: (context, state) => const QiblaScreen(),
      ),
      // Screenshot-only: renders the qibla screen in a chosen state so the
      // states can be reviewed without a phone in hand.
      // Screenshot-only: the place picker on its own, so its list and search
      // field can be reviewed without opening the sheet.
      GoRoute(
        path: '/placepicker',
        builder: (context, state) => const Scaffold(
          body: SafeArea(child: QiblaPlacePicker(current: 'القاهرة')),
        ),
      ),
      GoRoute(
        path: '/qiblapreview',
        builder: (context, state) {
          final q = state.uri.queryParameters;
          final stage = switch (q['state']) {
            'permission' => QiblaStage.permissionNeeded,
            'denied' => QiblaStage.denied,
            'off' => QiblaStage.locationOff,
            'sensor' => QiblaStage.sensorMissing,
            _ => QiblaStage.ready,
          };
          final accuracy = switch (q['accuracy']) {
            'low' => CompassAccuracy.low,
            'medium' => CompassAccuracy.medium,
            _ => CompassAccuracy.high,
          };
          return QiblaScreen(
            preview: QiblaPreview(
              stage: stage,
              accuracy: accuracy,
              heading: double.tryParse(q['heading'] ?? '') ?? 0,
              declination: double.tryParse(q['decl'] ?? ''),
            ),
          );
        },
      ),
      GoRoute(
        path: '/qasas',
        builder: (context, state) => const QasasScreen(),
      ),
      GoRoute(
        path: '/qasas/anbiya',
        builder: (context, state) => const QasasAnbiyaScreen(),
      ),
      GoRoute(
        path: '/qasas/anbiya/:n',
        builder: (context, state) => QasasAnbiyaNarrationScreen(
          number: int.tryParse(state.pathParameters['n'] ?? '') ?? 1,
        ),
      ),
      GoRoute(
        path: '/qasas/:n',
        builder: (context, state) => QasasSurahScreen(
          number: int.tryParse(state.pathParameters['n'] ?? '') ?? 1,
        ),
      ),
      GoRoute(
        path: '/seerah',
        builder: (context, state) => const SeerahScreen(),
      ),
      GoRoute(
        path: '/seerah/:book',
        builder: (context, state) => SeerahBookScreen(
          book: int.tryParse(state.pathParameters['book'] ?? '') ?? 1,
        ),
      ),
      GoRoute(
        path: '/seerah/:book/:n',
        builder: (context, state) => SeerahNarrationScreen(
          book: int.tryParse(state.pathParameters['book'] ?? '') ?? 1,
          number: int.tryParse(state.pathParameters['n'] ?? '') ?? 1,
        ),
      ),
      GoRoute(
        path: '/cities-prayers',
        builder: (context, state) => const CityPrayersScreen(),
      ),
      GoRoute(
        path: '/asma',
        builder: (context, state) => const AsmaScreen(),
      ),
      GoRoute(
        path: '/hadith',
        builder: (context, state) => const HadithScreen(),
      ),
      GoRoute(
        path: '/hadith/:n',
        builder: (context, state) => HadithDetailScreen(
          number: int.tryParse(state.pathParameters['n'] ?? '') ?? 1,
        ),
      ),
      GoRoute(
        path: '/audio',
        builder: (context, state) => const AudioLibraryScreen(),
      ),
      GoRoute(
        path: '/audio/saved',
        builder: (context, state) => const SavedAudioScreen(),
      ),
      GoRoute(
        path: '/audio/:id',
        builder: (context, state) => ReciterAudioScreen(
          reciterId: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
        ),
      ),
      GoRoute(
        path: '/kutub',
        builder: (context, state) => KutubScreen(
          focusSearch: state.uri.queryParameters['search'] == '1',
        ),
      ),
      GoRoute(
        path: '/kutub/:book',
        builder: (context, state) =>
            KutubBookScreen(book: state.pathParameters['book'] ?? 'bukhari'),
      ),
      GoRoute(
        path: '/kutub/:book/by/:n',
        builder: (context, state) => KutubHadithScreen(
          book: state.pathParameters['book'] ?? 'bukhari',
          number: state.pathParameters['n'],
        ),
      ),
      GoRoute(
        path: '/rijal',
        builder: (context, state) =>
            NarratorScreen(name: state.uri.queryParameters['name'] ?? ''),
      ),
      GoRoute(
        path: '/kids',
        builder: (context, state) => const KidsScreen(),
      ),
      GoRoute(
        path: '/kids/entry/:id',
        builder: (context, state) =>
            KidsEntryScreen(id: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        path: '/kids/stories',
        builder: (context, state) => const KidsStoriesScreen(),
      ),
      GoRoute(
        path: '/kids/story/:id',
        builder: (context, state) =>
            KidsStoryScreen(id: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        path: '/kids/surahs',
        builder: (context, state) => const KidsSurahsScreen(),
      ),
      GoRoute(
        path: '/kutub/:book/:i',
        builder: (context, state) => KutubHadithScreen(
          book: state.pathParameters['book'] ?? 'bukhari',
          index: int.tryParse(state.pathParameters['i'] ?? '') ?? 0,
        ),
      ),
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
            pageBuilder: (context, state) =>
                _fadePage(const HomeScreen(), state),
          ),
          GoRoute(
            path: '/quran',
            pageBuilder: (context, state) =>
                _fadePage(const QuranLibraryScreen(), state),
            routes: [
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
                routes: [
                  GoRoute(
                    path: ':reciter',
                    builder: (context, state) => ReciterSurahsScreen(
                        reciterId: state.pathParameters['reciter'] ?? ''),
                    routes: [
                      GoRoute(
                        path: ':surah',
                        builder: (context, state) => ReciterPlayerScreen(
                          reciterId: state.pathParameters['reciter'] ?? '',
                          surah: int.tryParse(
                                  state.pathParameters['surah'] ?? '') ??
                              1,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: '/adhkar',
            pageBuilder: (context, state) => _fadePage(
                AdhkarScreen(requestedSet: state.uri.queryParameters['set']),
                state),
          ),
          GoRoute(
            path: '/sections',
            pageBuilder: (context, state) =>
                _fadePage(const SectionsScreen(), state),
          ),
          GoRoute(
            path: '/tasbeeh',
            pageBuilder: (context, state) =>
                _fadePage(const TasbeehScreen(), state),
          ),
          GoRoute(
            path: '/prayer',
            pageBuilder: (context, state) =>
                _fadePage(const PrayerTimesScreen(), state),
          ),
          GoRoute(
            path: '/settings',
            pageBuilder: (context, state) =>
                _fadePage(const SettingsScreen(), state),
          ),
        ],
      ),
    ],
  );
});

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.child});
  final Widget child;

  @override
  State<MainShell> createState() => _MainShellState();
}

/// Back walks the app, not the phone's task. A screen that was opened from
/// another one goes back to it; a tab that was reached from the bar goes back
/// to الرئيسية; only الرئيسية itself leaves, and only on the second press.
class _MainShellState extends State<MainShell> {
  static const _exitWindow = Duration(seconds: 2);
  DateTime? _lastBackAt;

  void _onBack() {
    final router = GoRouter.of(context);
    if (router.canPop()) {
      router.pop();
      return;
    }
    final location = GoRouterState.of(context).uri.path;
    if (location != '/home') {
      router.go('/home');
      return;
    }
    final now = DateTime.now();
    final last = _lastBackAt;
    if (last != null && now.difference(last) <= _exitWindow) {
      SystemNavigator.pop();
      return;
    }
    _lastBackAt = now;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('دوس رجوع تاني للخروج',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontFamily: AppTypography.arabicUiFontFamily,
                color: AppColors.textPrimary)),
        backgroundColor: AppColors.glassFill,
        duration: _exitWindow,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: AppColors.glassBorder)),
      ));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _onBack();
      },
      child: Scaffold(
        body: widget.child,
        bottomNavigationBar: AppBottomNav(
            location: GoRouterState.of(context).uri.toString()),
      ),
    );
  }
}

/// The app's five doors plus the audio library.
///
/// Six is the most this bar holds at a phone's width without the labels
/// crowding, so the extra seat went to the audio library.
/// there — and nothing moved out: «الأقسام» is the only door to the sections
/// that are not in the bar, and folding it away would bury them.
class AppBottomNav extends ConsumerWidget {
  const AppBottomNav({super.key, required this.location});

  final String location;

  static const items = [
    ('/home', AppIcon.home, 'الرئيسية'),
    ('/prayer', AppIcon.prayer, 'الصلاة'),
    ('/quran', AppIcon.quran, 'المصحف'),
    ('/adhkar', AppIcon.adhkar, 'الأذكار'),
    ('/audio', AppIcon.headphones, 'الصوتيات'),
    ('/sections', AppIcon.sections, 'الأقسام'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Screens without a seat of their own light the one they belong to.
    final place = location.startsWith('/tasbeeh') ||
            location.startsWith('/dhikr')
        ? '/adhkar'
        : location.startsWith('/settings')
            ? '/sections'
            : location;
    var index = 0;
    for (var i = 0; i < items.length; i++) {
      if (place.startsWith(items[i].$1)) index = i;
    }

    // The expressive dock: cream, floating, one filled pill on the active
    // destination, labels under every icon. Same six entries, same routes, same
    // taps — only the skin changed.
    final dark = AppColors.isDark;
    final surface = dark ? Ex.greenDeep : Ex.groundLift;
    final activeFill = dark ? Ex.goldLight : Ex.green;
    final activeInk = dark ? Ex.greenDeep : Ex.groundLift;
    final restInk = dark ? Ex.goldLight : Ex.mist;

    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Container(
        height: 66,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(Ex.rDock),
          boxShadow: const [
            BoxShadow(
                color: Color(0x26000000), blurRadius: 24, offset: Offset(0, 12))
          ],
        ),
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => context.go(items[i].$1),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    decoration: BoxDecoration(
                      color: i == index ? activeFill : Colors.transparent,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AppIconView(
                          items[i].$2,
                          size: 19.5,
                          strokeWidth: i == index ? 1.85 : 1.6,
                          color: i == index
                              ? activeInk
                              : restInk.withOpacity(0.85),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          items[i].$3,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTypography.arabicUiFontFamily,
                            fontSize: 9.5,
                            height: 1.15,
                            fontWeight: i == index
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: i == index ? activeInk : restInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
}
  }
