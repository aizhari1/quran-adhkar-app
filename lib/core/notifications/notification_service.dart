import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'adhkar_times.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:flutter_timezone/flutter_timezone.dart';

class NotificationService {
  NotificationService();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const morningId = 1001;
  static const eveningId = 1002;

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();
    try {
      final name = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(name));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    const android = AndroidInitializationSettings('ic_stat');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    _initialized = true;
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
        await _scheduleAt(2000 + d, 'أذكار الصباح', times[d].$1);
      }
      if (eveningEnabled) {
        await _scheduleAt(2100 + d, 'أذكار المساء', times[d].$2);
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

  Future<void> _scheduleAt(int id, String title, DateTime time) async {
    if (time.isBefore(DateTime.now())) return;
    try {
      await _plugin.zonedSchedule(
        id,
        title,
        'حان وقت $title',
        tz.TZDateTime.from(time, tz.local),
        const NotificationDetails(
          android: AndroidNotificationDetails('adhkar_channel', 'أذكار',
              importance: Importance.high, priority: Priority.high),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('schedule failed: $e');
    }
  }

  Future<void> showTestNotification() async {
    await init();
    await _plugin.show(
      9999,
      'Quran & Adhkar',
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
