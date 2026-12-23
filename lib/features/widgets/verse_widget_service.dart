import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class VerseWidgetData {
  final int surahNumber;
  final int ayahNumber;
  final String surahNameArabic;
  final String textArabic;
  final String? translation;
  final int pageNumber;

  const VerseWidgetData({
    required this.surahNumber,
    required this.ayahNumber,
    required this.surahNameArabic,
    required this.textArabic,
    this.translation,
    this.pageNumber = 1,
  });
}

class VerseWidgetService {
  static const fallback = VerseWidgetData(
    surahNumber: 1,
    ayahNumber: 1,
    surahNameArabic: 'الفاتحة',
    textArabic: 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
    translation:
        'In the name of Allah, the Entirely Merciful, the Especially Merciful.',
    pageNumber: 1,
  );

  Future<void> init() async {}

  static const _channel = MethodChannel('athkar/ayah_widget');

  /// Hands an ayah to the home-screen widget.
  ///
  /// AyahWidgetProvider reads flutter.ayah_overlay_pool, flutter.ayah_overlay_text,
  /// flutter.ayah_overlay_ref and flutter.widget_ayah_index, and nothing else.
  /// This used to write a different set of keys the provider never looked at,
  /// which is why the app could never change what the widget showed.
  Future<void> updateVerse(VerseWidgetData data) async {
    final p = await SharedPreferences.getInstance();
    final ref = '${data.surahNumber}:${data.ayahNumber}';
    final pinned = p.getBool('widget_ayah_pinned') ?? false;
    final existing = _decode(p.getString('ayah_overlay_pool'));
    final pool = <Map<String, String>>[
      // When he has flipped the card himself, the new ayah goes to the end of
      // the queue and the index is left alone: opening the app must not put the
      // card back on the ayah the app would have picked.
      if (pinned) ...existing.where((item) => item['r'] != ref),
      if (!pinned) {'t': data.textArabic, 'r': ref},
      if (!pinned) ...existing.where((item) => item['r'] != ref),
      if (pinned) {'t': data.textArabic, 'r': ref},
    ];
    await p.setString('ayah_overlay_pool', jsonEncode(pool));
    await p.setString('ayah_overlay_text', data.textArabic);
    await p.setString('ayah_overlay_ref', _reference(ref, data.surahNameArabic, data.ayahNumber));
    if (!pinned) await p.setInt('widget_ayah_index', 0);
    await refreshWidget();
  }

  /// Asks Android to redraw the card now, instead of at its next update.
  Future<void> refreshWidget() async {
    try {
      await _channel.invokeMethod<void>('refresh');
    } catch (_) {
      // No home screen to redraw here (tests, other platforms).
    }
  }

  static String _reference(String ref, String surahName, int ayah) {
    final digits = '٠١٢٣٤٥٦٧٨٩';
    final arabic = ayah.toString().split('').map((c) {
      final n = int.tryParse(c);
      return n == null ? c : digits[n];
    }).join();
    return '$surahName $arabic';
  }

  static List<Map<String, String>> _decode(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw);
      if (list is! List) return const [];
      return [
        for (final item in list)
          if (item is Map && item['t'] is String && item['r'] is String)
            {'t': item['t'] as String, 'r': item['r'] as String},
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<void> showFallback() => updateVerse(fallback);

  /// Moves the card to the next ayah in the pool, the same way a tap does.
  Future<VerseWidgetData?> advanceToNext() async {
    final p = await SharedPreferences.getInstance();
    final pool = _decode(p.getString('ayah_overlay_pool'));
    if (pool.isEmpty) {
      await showFallback();
      return fallback;
    }
    final next = ((p.getInt('widget_ayah_index') ?? 0) + 1) % pool.length;
    await p.setInt('widget_ayah_index', next);
    await refreshWidget();
    return null;
  }
}

final verseWidgetServiceProvider = Provider<VerseWidgetService>((ref) {
  return VerseWidgetService();
});
