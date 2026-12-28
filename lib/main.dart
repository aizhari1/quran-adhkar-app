import 'dart:async';

import 'package:flutter/material.dart';

import 'features/settings/data/ayah_overlay.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme/app_theme.dart';
import 'core/theme/app_colors.dart';
import 'core/seasonal/season.dart';
import 'core/theme/islamic_background.dart';
import 'core/notifications/adhkar_times.dart';
import 'core/routing/app_router.dart';
import 'core/notifications/notification_service.dart';
import 'features/settings/presentation/settings_screen.dart';
import 'features/widgets/hijri_widget_cache.dart';
import 'features/widgets/verse_widget_service.dart';

/// Work that is not needed for the first frame, run once the app is on screen.
Future<void> _afterFirstFrame() async {
  try {
    final widgetService = VerseWidgetService();
    await widgetService.init();
    await widgetService.showFallback();
  } catch (_) {}
  try {
    await HijriWidgetCache.write();
  } catch (_) {}
  try {
    await syncAdhkarTimes();
    // The widget rotates the same ayahs the unlock card uses, so the pool has
    // to exist even if the overlay was never switched on.
    await AyahOverlay.seed();
  } catch (_) {}
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  WidgetsBinding.instance.addPostFrameCallback((_) => _afterFirstFrame());

  // The mushaf page measures every word to lay out its fifteen lines, so the
  // Arabic families have to be loaded before the first frame or the page is
  // measured against a fallback font and the lines come out wrong.
  try {
    await Future.wait([
      (FontLoader('ScheherazadeNew')
            ..addFont(
                rootBundle.load('assets/fonts/ScheherazadeNew-Regular.ttf')))
          .load(),
      (FontLoader('Amiri')
            ..addFont(rootBundle.load('assets/fonts/Amiri-Regular.ttf')))
          .load(),
      (FontLoader('IBMPlexSansArabic')
            ..addFont(
                rootBundle.load('assets/fonts/IBMPlexSansArabic-Regular.ttf'))
            ..addFont(
                rootBundle.load('assets/fonts/IBMPlexSansArabic-Medium.ttf'))
            ..addFont(
                rootBundle.load('assets/fonts/IBMPlexSansArabic-SemiBold.ttf')))
          .load(),
    ]);
  } catch (_) {}

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
  ));

  // Only the launch route has to be known before the first frame, because it
  // decides the first screen. Everything else here is scheduled work that can
  // run after the app is visible: doing it before runApp held the window on a
  // blank screen for as long as it took.
  String? launchRoute;
  try {
    launchRoute = await NotificationService().launchRoute();
  } catch (_) {}

  // A home-screen widget or the unlock card carries the ayah it was showing.
  try {
    const launch = MethodChannel('athkar/launch');
    launchRoute ??= await launch.invokeMethod<String>('initialRoute');
    launch.setMethodCallHandler((call) async {
      if (call.method == 'navigate') {
        final route = call.arguments;
        if (route is String && route.isNotEmpty) rootRouter?.go(route);
      }
      return null;
    });
  } catch (_) {}

  // Stale alarms outlive the switch that made them: a salawat schedule set on
  // an earlier build keeps firing every quarter of an hour after the toggle
  // reads off, because only flipping the toggle clears it. Reconcile at start.
  // The other reminders go first: the ninety-six salawat alarms take seconds
  // to arm, and a launch cut short used to leave everything after them unset.
  unawaited(Future(() async {
    final service = NotificationService();
    try {
      await service.resyncAll();
    } catch (_) {}
    try {
      await service.scheduleSalawat();
    } catch (_) {}
  }));

  runApp(
    ProviderScope(
      overrides: [
        notificationLaunchRouteProvider.overrideWithValue(launchRoute)
      ],
      child: const QuranAdhkarApp(),
    ),
  );
}

class QuranAdhkarApp extends ConsumerStatefulWidget {
  const QuranAdhkarApp({super.key});

  @override
  ConsumerState<QuranAdhkarApp> createState() => _QuranAdhkarAppState();
}

class _QuranAdhkarAppState extends ConsumerState<QuranAdhkarApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// In "follow the phone" the theme has to move when the phone does.
  @override
  void didChangePlatformBrightness() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(goRouterProvider);
    // Handed to the native side so a widget or overlay tap can navigate here.
    rootRouter = router;
    // A tapped reminder opens the set it was about, once the router is ready.
    NotificationService.onTapRoute = (route) {
      try {
        if (mounted) router.go(route);
      } catch (_) {}
    };
    final settings = ref.watch(appSettingsProvider);
    final platformDark =
        WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark;
    final isDark = settings.themeMode == ThemeMode.dark ||
        (settings.themeMode == ThemeMode.system && platformDark);
    // The season is decided once here and read by every token that carries it,
    // so the whole app changes together rather than screen by screen.
    final season = settings.seasonalTheming ? seasonFor(DateTime.now()) : null;
    AppColors.setSeason(season?.palette);

    return MaterialApp.router(
      // The palette is read by const subtrees, which Flutter will not rebuild on
      // its own. Keying the app to the theme rebuilds the whole tree when it
      // changes, so no part of the interface is left in the other theme.
      key: ValueKey('theme-$isDark-${season?.kind}'),
      title: 'مدكر',
      debugShowCheckedModeBanner: false,
      theme: isDark ? AppTheme.dark : AppTheme.light,
      builder: (context, child) => IslamicBackground(child: child!),
      locale: Locale(settings.languageCode),
      routerConfig: router,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('ar'),
        Locale('en'),
        Locale('fr'),
        Locale('tr'),
        Locale('id'),
        Locale('ur'),
        Locale('bn'),
        Locale('ms'),
      ],
    );
  }
}
