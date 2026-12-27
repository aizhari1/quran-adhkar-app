import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:shared_preferences/shared_preferences.dart';
import 'adhkar_times.dart';
import 'reminder_sound.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../routing/launch_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:flutter_timezone/flutter_timezone.dart';

class NotificationService {
  factory NotificationService() => _instance;
  NotificationService._();
  static final _instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const morningId = 1001;
  static const eveningId = 1002;
  static const khatmaId = 2400;

  static const _soundKey = 'reminder_sound';

  /// What reminders sound like. Default is the phone's own notification sound.
  Future<ReminderSound> reminderSound() async {
    final p = await SharedPreferences.getInstance();
    return reminderSoundById(p.getString(_soundKey));
  }

  Future<void> setReminderSound(String id) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_soundKey, id);
  }

  Future<void>? _initializing;

  /// Set by the app root so a tapped reminder opens the set it was about.
  static void Function(String route)? onTapRoute;

  Future<void> init() => _initializing ??= _init();

  Future<void> _init() async {
    if (kIsWeb) return;

    tz_data.initializeTimeZones();
    try {
      final name = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(name));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    const android = AndroidInitializationSettings('ic_stat');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: (response) {
        final route = response.payload;
        if (route != null && route.isNotEmpty) onTapRoute?.call(route);
      },
    );
  }

  Future<String?> launchRoute() async {
    if (kIsWeb) return null;
    await init();
    final launch = await _plugin.getNotificationAppLaunchDetails();
    return launch?.didNotificationLaunchApp == true
        ? launch?.notificationResponse?.payload
        : null;
  }

  static int _itemAlarmId(int itemId) => 100000 + itemId;

  Future<TimeOfDay?> itemReminderTime(int itemId) async {
    final p = await SharedPreferences.getInstance();
    final minutes = p.getInt('adhkar_item_time_$itemId');
    if (minutes == null) return null;
    return TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
  }

  Future<void> setItemReminder(int itemId, String text, TimeOfDay? time) async {
    await init();
    final p = await SharedPreferences.getInstance();
    final id = _itemAlarmId(itemId);
    if (time == null) {
      await _plugin.cancel(id);
      await p.remove('adhkar_item_time_$itemId');
      return;
    }
    final now = tz.TZDateTime.now(tz.local);
    var next = tz.TZDateTime(
        tz.local, now.year, now.month, now.day, time.hour, time.minute);
    if (!next.isAfter(now)) {
      next = tz.TZDateTime(
          tz.local, now.year, now.month, now.day + 1, time.hour, time.minute);
    }
    final runes = text.runes.toList();
    final body = runes.length > 100
        ? '${String.fromCharCodes(runes.take(100)).trimRight()}…'
        : text;
    await _plugin.zonedSchedule(
      id,
      'تذكير بالذكر',
      body,
      next,
      NotificationDetails(
        android: reminderDetails(await reminderSound(), 'أذكار'),
        iOS: const DarwinNotificationDetails(),
      ),
      payload: resolveLaunchRoute('/adhkar/item/$itemId'),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
    await p.setInt('adhkar_item_time_$itemId', time.hour * 60 + time.minute);
  }

  Future<void> scheduleDailyAdhkar({
    required bool morningEnabled,
    required bool eveningEnabled,
    int morningHour = 6,
    int morningMinute = 30,
    int eveningHour = 17,
    int eveningMinute = 30,
  }) async {
    await init();
    await cancelAdhkar();

    final times = await syncAdhkarTimes();
    for (var d = 0; d < times.length; d++) {
      if (morningEnabled) {
        await _scheduleAt(2000 + d, 'أذكار الصباح', times[d].$1,
            route: '/adhkar?set=morning');
      }
      if (eveningEnabled) {
        await _scheduleAt(2100 + d, 'أذكار المساء', times[d].$2,
            route: '/adhkar?set=evening');
      }
    }
    await scheduleVoice();
  }

  static const _voice = [
    "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ",
    "أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ",
    "لاَ إِلَهَ إِلاَّ أَنْتَ سُبْحَانَكَ إِنِّي كُنْتُ مِنَ الظّالِمِينَ",
    "سُبْحَانَ اللَّهِ!",
    "حَسْبِيَ اللَّهُ لاَ إِلَهَ إِلاَّ هُوَ عَلَيهِ تَوَكَّلتُ وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ",
    "رَضِيتُ بِاللَّهِ رَبَّاً، وَبِالْإِسْلاَمِ دِيناً، وَبِمُحَمَّدٍ صلى الله عليه وسلم نَبِيّاً",
    "لاَ إِلَهَ إِلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ",
    "لاَ إِلَهَ إِلاَّ اللَّهُ، وَحْدَهُ لاَ شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ",
  ];

  // One channel per clip: Android fixes a channel's sound when it is created.
  NotificationDetails _voiceDetails(int i) => NotificationDetails(
        android: AndroidNotificationDetails('zikr_$i', 'ذكر صوتي ${i + 1}',
            importance: Importance.high,
            priority: Priority.high,
            sound: RawResourceAndroidNotificationSound('zikr_$i'),
            styleInformation: BigTextStyleInformation(_voice[i])),
      );

  /// Every 3 hours from 9:00 to 21:00 for a week, rotating through the clips.
  Future<void> scheduleVoice() async {
    await init();
    for (var id = 3000; id < 3035; id++) {
      await _plugin.cancel(id);
    }
    final p = await SharedPreferences.getInstance();
    if (!(p.getBool('settings_notif') ?? true) ||
        !(p.getBool('voice_enabled') ?? true)) {
      return;
    }
    final now = DateTime.now();
    var id = 3000;
    for (var d = 0; d < 7; d++) {
      for (var hour = 9; hour <= 21; hour += 3) {
        final time = DateTime(now.year, now.month, now.day + d, hour);
        final i = (id - 3000 + now.day) % _voice.length;
        final slot = id++;
        if (time.isBefore(now)) continue;
        try {
          await _plugin.zonedSchedule(slot, 'ذكر الله', _voice[i],
              tz.TZDateTime.from(time, tz.local), _voiceDetails(i),
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              uiLocalNotificationDateInterpretation:
                  UILocalNotificationDateInterpretation.absoluteTime);
        } catch (e) {
          debugPrint('voice schedule failed: $e');
        }
      }
    }
  }

  // ---------------------------------------------------------- salawat 15m

  static const _salawatKey = 'salawat_15_enabled';
  static const _salawatFirst = 4100;
  static const _salawatSlots = 96;

  /// Quiet hours: on by default, 23:00 to 06:00. Ninety-six alarms a day is
  /// the user's call; being woken at three in the morning every quarter of an hour is
  /// not a default to ship unasked. Both ends are the user's to move, and the whole
  /// thing switches off.
  static const quietOnKey = 'salawat_quiet_on';
  static const quietStartKey = 'salawat_quiet_start';
  static const quietEndKey = 'salawat_quiet_end';
  static const defaultQuietStart = 23 * 60;
  static const defaultQuietEnd = 6 * 60;

  static Future<(bool, int, int)> quietHours() async {
    final p = await SharedPreferences.getInstance();
    return (
      p.getBool(quietOnKey) ?? true,
      p.getInt(quietStartKey) ?? defaultQuietStart,
      p.getInt(quietEndKey) ?? defaultQuietEnd,
    );
  }

  static bool _inQuiet(int minutes, int start, int end) {
    if (start == end) return false;
    if (start < end) return minutes >= start && minutes < end;
    return minutes >= start || minutes < end;
  }

  Future<bool> salawatEnabled() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(_salawatKey) ?? false;
  }

  Future<void> setSalawatEnabled(bool enabled) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_salawatKey, enabled);
    await scheduleSalawat();
  }

  /// «اللهم صل على سيدنا محمد» every quarter of an hour, in the supplied recording.
  ///
  /// Scheduled with the operating system, not with a Dart timer: 96
  /// notifications, one per quarter hour, each repeating daily at its own
  /// wall-clock time. They fire with the app closed and the phone in Doze,
  /// because the alarm belongs to the OS and not to the process.
  ///
  /// They are inexact alarms (inexactAllowWhileIdle), which is what avoids
  /// asking for the SCHEDULE_EXACT_ALARM permission — the one Android 12+
  /// makes the user grant by hand. The cost is that Doze may move a slot by a
  /// few minutes; it will not drop it.
  /// Arms every reminder the user left switched on.
  ///
  /// Each reminder was only armed when its own switch was touched, and an
  /// install or a reinstall wipes the system's alarms: after every new build
  /// the app came back with the quarter-hour salawat and nothing else. This
  /// runs at launch and puts back what the stored switches say.
  Future<void> resyncAll() async {
    await init();
    final p = await SharedPreferences.getInstance();
    if (!(p.getBool('settings_notif') ?? true)) return;

    await scheduleDailyAdhkar(
      morningEnabled: p.getBool('settings_morning') ?? true,
      eveningEnabled: p.getBool('settings_evening') ?? true,
    );

    if (p.getBool('wird_reminder_on') ?? false) {
      await scheduleWirdDaily(
        p.getInt('wird_reminder_hour') ?? 20,
        p.getInt('wird_reminder_minute') ?? 0,
      );
    }
  }

  Future<void> scheduleSalawat() async {
    await init();
    for (var i = 0; i < _salawatSlots; i++) {
      await _plugin.cancel(_salawatFirst + i);
    }
    final p = await SharedPreferences.getInstance();
    if (!(p.getBool(_salawatKey) ?? false)) return;
    if (!(p.getBool('settings_notif') ?? true)) return;
    final (quiet, quietStart, quietEnd) = await quietHours();
    final now = tz.TZDateTime.now(tz.local);
    for (var i = 0; i < _salawatSlots; i++) {
      final minuteOfDay = (i ~/ 4) * 60 + (i % 4) * 15;
      if (quiet && _inQuiet(minuteOfDay, quietStart, quietEnd)) continue;
      final at = tz.TZDateTime(
          tz.local, now.year, now.month, now.day, i ~/ 4, (i % 4) * 15);
      try {
        await _plugin.zonedSchedule(
          _salawatFirst + i,
          'اللهم صل على سيدنا محمد',
          'الصلاة على النبي ﷺ',
          at,
          NotificationDetails(
            android: AndroidNotificationDetails(
              'salawat_15',
              'الصلاة على النبي كل ربع ساعة',
              channelDescription: 'تذكير بالصلاة على النبي كل ١٥ دقيقة',
              importance: Importance.high,
              priority: Priority.high,
              sound: const RawResourceAndroidNotificationSound('zikr_8'),
              styleInformation:
                  const BigTextStyleInformation('اللهم صل على سيدنا محمد'),
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      } catch (e) {
        debugPrint('salawat slot $i failed: $e');
      }
    }
  }

  /// One right now, so the switch can be heard before it is trusted.
  Future<void> testSalawat() async {
    await init();
    await _plugin.show(
      4199,
      'اللهم صل على سيدنا محمد',
      'الصلاة على النبي ﷺ',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'salawat_15',
          'الصلاة على النبي كل ربع ساعة',
          channelDescription: 'تذكير بالصلاة على النبي كل ١٥ دقيقة',
          importance: Importance.high,
          priority: Priority.high,
          sound: RawResourceAndroidNotificationSound('zikr_8'),
        ),
      ),
    );
  }

  Future<void> testVoice() async {
    await init();
    final i = DateTime.now().second % _voice.length;
    await _plugin.show(3999, 'ذكر الله', _voice[i], _voiceDetails(i));
  }

  Future<void> cancelAdhkar() async {
    for (var id = 3000; id < 3035; id++) {
      await _plugin.cancel(id);
    }
    await _plugin.cancel(morningId);
    await _plugin.cancel(eveningId);
    for (var d = 0; d < 14; d++) {
      await _plugin.cancel(2000 + d);
      await _plugin.cancel(2100 + d);
    }
  }

  Future<void> _scheduleAt(int id, String title, DateTime time,
      {String? route}) async {
    if (time.isBefore(DateTime.now())) return;
    try {
      await _plugin.zonedSchedule(
        id,
        title,
        'اضغط لتفتح $title',
        tz.TZDateTime.from(time, tz.local),
        NotificationDetails(
          android: reminderDetails(await reminderSound(), 'أذكار'),
          iOS: const DarwinNotificationDetails(),
        ),
        payload: resolveLaunchRoute(route),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('schedule failed: $e');
    }
  }

  /// Asks for the notification permission (Android 13+). A no is respected:
  /// the caller keeps the reminder switch off and says why.
  Future<bool> requestPermission() async {
    await init();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      return await ios.requestPermissions(
              alert: true, badge: true, sound: true) ??
          false;
    }
    return false;
  }

  /// The daily wird reminder: one repeating alarm at the hour the user picked,
  /// opening the khatma. The body is deliberately not the page range: the
  /// range moves every day and a scheduled notification would carry
  /// yesterday's. The screen the user lands on shows today's.
  Future<void> scheduleKhatmaDaily({required int hour, required int minute}) async {
    await init();
    final p = await SharedPreferences.getInstance();
    final now = tz.TZDateTime.now(tz.local);
    var next = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (!next.isAfter(now)) next = next.add(const Duration(days: 1));
    await _plugin.zonedSchedule(
      khatmaId,
      'ورد الختمة',
      'ورد النهاردة مستنيك — افتح الختمة واقرأ صفحتك',
      next,
      NotificationDetails(
        android: reminderDetails(await reminderSound(), 'تذكير الختمة'),
        iOS: const DarwinNotificationDetails(),
      ),
      payload: resolveLaunchRoute('/quran/khatma'),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
    await p.setBool('khatma_reminder_on', true);
    await p.setInt('khatma_reminder_time', hour * 60 + minute);
  }

  Future<void> cancelKhatmaDaily() async {
    await init();
    await _plugin.cancel(khatmaId);
    final p = await SharedPreferences.getInstance();
    await p.setBool('khatma_reminder_on', false);
  }

  /// The hour the user chose for the wird reminder, or null when it is off.
  Future<TimeOfDay?> khatmaReminderTime() async {
    final p = await SharedPreferences.getInstance();
    if (p.getBool('khatma_reminder_on') != true) return null;
    final minutes = p.getInt('khatma_reminder_time') ?? 20 * 60;
    return TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
  }

  /// A repeating daily reminder at a time the user picked, for one adhkar slot.
  /// Used instead of the prayer-derived series once a time is chosen by hand.
  Future<void> scheduleAdhkarPicked(
      int id, String title, String body, int hour, int minute,
      {String? route}) async {
    await init();
    try {
      await _plugin.cancel(id);
      final now = tz.TZDateTime.now(tz.local);
      var next =
          tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
      if (!next.isAfter(now)) next = next.add(const Duration(days: 1));
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        next,
        NotificationDetails(
          android: reminderDetails(await reminderSound(), 'أذكار'),
          iOS: const DarwinNotificationDetails(),
        ),
        payload: resolveLaunchRoute(route),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('adhkar schedule failed: $e');
    }
  }

  /// The daily wird reminder: one repeating alarm at the hour the user picked.
  /// Inexact on purpose, since exact alarms need a separate Android grant.
  Future<void> scheduleWirdDaily(int hour, int minute) async {
    await init();
    try {
      await _plugin.cancel(2300);
      final now = tz.TZDateTime.now(tz.local);
      var next =
          tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
      if (!next.isAfter(now)) next = next.add(const Duration(days: 1));
      await _plugin.zonedSchedule(
        2300,
        'وردك اليومي',
        'كمّل ورد النهاردة — التطبيق ماشي معاك بالترتيب',
        next,
        const NotificationDetails(
          android: AndroidNotificationDetails('wird_channel', 'الورد اليومي',
              importance: Importance.high, priority: Priority.high),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('wird schedule failed: $e');
    }
  }

  Future<void> cancelWird() async {
    await init();
    await _plugin.cancel(2300);
  }

  Future<void> showTestNotification() async {
    await init();
    await _plugin.show(
      9999,
      'مدكر',
      'الإشعارات تعمل بشكل صحيح',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'adhkar_channel',
          'أذكار',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }
}

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});
