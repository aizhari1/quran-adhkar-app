import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../quran/data/surah_metadata.dart';

/// The ayah at unlock: the service that shows it is Android's, so this class
/// only asks for what it needs and keeps the ayah in the storage that service
/// reads.
class AyahOverlay {
  static const _channel = MethodChannel('athkar/overlay');

  static Future<bool> canDraw() async =>
      await _channel.invokeMethod<bool>('canDrawOverlays') ?? false;

  static Future<void> requestOverlay() =>
      _channel.invokeMethod('requestOverlay');

  static Future<bool> ignoringBattery() async =>
      await _channel.invokeMethod<bool>('ignoringBattery') ?? true;

  static Future<void> requestBattery() =>
      _channel.invokeMethod('requestBattery');

  static Future<bool> notificationsAllowed() async =>
      await _channel.invokeMethod<bool>('notificationsAllowed') ?? true;

  /// Draw the card right now, without locking the phone. Used by «جرّب دلوقتي»
  /// so a missing grant shows up in seconds instead of at the next unlock.
  static Future<void> test() => _channel.invokeMethod('testOverlay');


  /// Draw the card right now, without locking the phone. Used by «جرّب دلوقتي»
  /// so a missing grant shows up in seconds instead of at the next unlock.

  static Future<void> setEnabled(bool on, {String? ayah, String? ref}) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('ayah_overlay_on', on);
    if (ayah != null) await p.setString('ayah_overlay_text', ayah);
    if (ref != null) await p.setString('ayah_overlay_ref', ref);
    await _channel.invokeMethod('setEnabled', {'on': on});
  }

  static Future<bool> enabled() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool('ayah_overlay_on') ?? false;
  }

  /// Short ayat to rotate through, so the card is not the same line every
  /// unlock. Taken from the app's own mushaf data (surah:ayah kept as the
  /// reference).
  static const pool = <(String, String)>[
    ('بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ', '1:1'),
    ('ٱلۡحَمۡدُ لِلَّهِ رَبِّ ٱلۡعَٰلَمِينَ', '1:2'),
    ('إِيَّاكَ نَعۡبُدُ وَإِيَّاكَ نَسۡتَعِينُ', '1:5'),
    ('ٱهۡدِنَا ٱلصِّرَٰطَ ٱلۡمُسۡتَقِيمَ', '1:6'),
    ('ذَٰلِكَ ٱلۡكِتَٰبُ لَا رَيۡبَۛ فِيهِۛ هُدࣰ ى لِّلۡمُتَّقِينَ', '2:2'),
    ('أَلَآ إِنَّهُمۡ هُمُ ٱلۡمُفۡسِدُونَ وَلَٰكِن لَّا يَشۡعُرُونَ', '2:12'),
    ('صُمُّۢ بُكۡمٌ عُمۡيࣱ فَهُمۡ لَا يَرۡجِعُونَ', '2:18'),
    ('ثُمَّ عَفَوۡنَا عَنكُم مِّنۢ بَعۡدِ ذَٰلِكَ لَعَلَّكُمۡ تَشۡكُرُونَ', '2:52'),
    ('ثُمَّ بَعَثۡنَٰكُم مِّنۢ بَعۡدِ مَوۡتِكُمۡ لَعَلَّكُمۡ تَشۡكُرُونَ', '2:56'),
    ('ٱلۡحَقُّ مِن رَّبِّكَ فَلَا تَكُونَنَّ مِنَ ٱلۡمُمۡتَرِينَ', '2:147'),
    ('فَٱذۡكُرُونِيٓ أَذۡكُرۡكُمۡ وَٱشۡكُرُواْ لِي وَلَا تَكۡفُرُونِ', '2:152'),
    ('فَإِنِ ٱنتَهَوۡاْ فَإِنَّ ٱللَّهَ غَفُورࣱ رَّحِيمࣱ‏', '2:192'),
    ('وَإِنۡ عَزَمُواْ ٱلطَّلَٰقَ فَإِنَّ ٱللَّهَ سَمِيعٌ عَلِيمࣱ‏', '2:227'),
    ('وَلِلۡمُطَلَّقَٰتِ مَتَٰعُۢ بِٱلۡمَعۡرُوفِۖ حَقًّا عَلَى ٱلۡمُتَّقِينَ', '2:241'),
    ('كَذَٰلِكَ يُبَيِّنُ ٱللَّهُ لَكُمۡ ءَايَٰتِهِۦ لَعَلَّكُمۡ تَعۡقِلُونَ', '2:242'),
  ];

  /// A short ayah to open the day with, so the card has something to show the
  /// moment it is switched on.
  /// The key the overlay service rotates through. Must match the string the
  /// service reads in `AyahOverlayService.nextAyah`.
  static const String rotatePoolKey = 'ayah_overlay_rotate_pool';
  static const String poolVersionKey = 'ayah_overlay_pool_version';

  static const openingText = 'وَقُل رَّبِّ زِدْنِي عِلْمًا';
  static const openingRef = 'طه ١١٤';

  static Future<void> seed() async {
    final p = await SharedPreferences.getInstance();
    if (p.getString('ayah_overlay_text') == null) {
      await p.setString('ayah_overlay_text', openingText);
      await p.setString('ayah_overlay_ref', openingRef);
    }
    // The queue is written once. Rewriting it on every launch would reorder
    // what the widget is showing under the user's own taps.
    // The rotation pool is the overlay's own. The home-screen widget owns
    // `ayah_overlay_pool` and rewrites it on every update, so sharing that key
    // left the overlay with one ayah and no way to move off it.
    // The pool carries what the card needs to draw itself: the ayah, its
    // reference, the surah it belongs to, its number in the surah, and the
    // Muyassar tafsir from our own bundled data. The version key rewrites an
    // older pool that carried only the first two.
    final version = p.getInt(poolVersionKey) ?? 0;
    if ((p.getString(rotatePoolKey) ?? '').isEmpty || version < 2) {
      Map<String, dynamic> tafsir = const {};
      try {
        tafsir = jsonDecode(
                await rootBundle.loadString('assets/tafsir/muyassar.json'))
            as Map<String, dynamic>;
      } catch (_) {}
      final encoded = jsonEncode([
        for (final entry in pool)
          {
            't': entry.$1,
            'r': entry.$2,
            'n': _surahNameOf(entry.$2),
            'a': _ayahOf(entry.$2),
            'f': (tafsir[entry.$2] as String?) ?? '',
          },
      ]);
      await p.setString(rotatePoolKey, encoded);
      await p.setInt(poolVersionKey, 2);
    }
  }
}

String _surahNameOf(String reference) {
  final parts = reference.split(':');
  final number = int.tryParse(parts.first.trim());
  if (number == null || number < 1 || number > 114) return '';
  return surahByNumber(number).nameArabic;
}

int _ayahOf(String reference) {
  final parts = reference.split(':');
  if (parts.length < 2) return 0;
  return int.tryParse(parts[1].trim()) ?? 0;
}

/// The grants this app needs to wake a phone that is asleep, and whether each
/// one is currently held.
///
/// Every state here is read from Android at the moment the screen opens, never
/// remembered: a grant the user revoked in Settings must show as missing the
/// next time he looks.
class WakeGrants {
  static const _channel = MethodChannel('athkar/overlay');

  static Future<bool> exactAlarms() async =>
      await _channel.invokeMethod<bool>('canExactAlarms') ?? true;

  static Future<void> requestExactAlarms() =>
      _channel.invokeMethod('requestExactAlarms');

  static Future<bool> fullScreen() async =>
      await _channel.invokeMethod<bool>('canFullScreenAdhan') ?? true;

  static Future<void> requestFullScreen() =>
      _channel.invokeMethod('allowFullScreenAdhan');

  static Future<bool> battery() async =>
      await _channel.invokeMethod<bool>('ignoringBattery') ?? true;

  static Future<void> requestBatteryExemption() =>
      _channel.invokeMethod('requestBattery');

  /// Opens this app's own notification settings, where a refused permission
  /// can be turned back on.
  static Future<void> openNotificationSettings() =>
      _channel.invokeMethod('openNotificationSettings');

  /// Opens the ColorOS autostart page when the phone has one. False means the
  /// page is not there and the written path has to be followed by hand.
  static Future<bool> openAutoStart() async =>
      await _channel.invokeMethod<bool>('openAutoStart') ?? false;
}
