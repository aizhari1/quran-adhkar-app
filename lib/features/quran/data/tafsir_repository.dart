import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Which tafsir the ayah screen shows, and whether it shows one at all.
enum TafsirSource { muyassar, ibnKathir, off }

const tafsirSourceKey = 'tafsir_source';

TafsirSource parseTafsirSource(String? raw) {
  switch (raw) {
    case 'ibn_kathir':
      return TafsirSource.ibnKathir;
    case 'off':
      return TafsirSource.off;
    default:
      return TafsirSource.muyassar;
  }
}

String tafsirSourceId(TafsirSource s) {
  switch (s) {
    case TafsirSource.muyassar:
      return 'muyassar';
    case TafsirSource.ibnKathir:
      return 'ibn_kathir';
    case TafsirSource.off:
      return 'off';
  }
}

/// al-Muyassar is bundled: the publisher declared it a free waqf granting
/// copying and republication, and it is small enough to ship, so the reading
/// block works offline. Ibn Kathir has no confirmed redistributable edition, so
/// it is fetched per ayah from the Quran.com content API and cached rather than
/// bundled.
class TafsirRepository {
  static const _resourceId = 14;
  static const _base = 'https://api.quran.com/api/v4/tafsirs';
  static Map<String, String>? _muyassar;

  Future<String?> forAyah(int surah, int ayah, TafsirSource source) async {
    if (source == TafsirSource.off) return null;
    if (source == TafsirSource.muyassar) return _bundled('$surah:$ayah');
    return _ibnKathir(surah, ayah);
  }

  Future<String?> _bundled(String key) async {
    try {
      _muyassar ??= (jsonDecode(
                  await rootBundle.loadString('assets/tafsir/muyassar.json'))
              as Map<String, dynamic>)
          .map((k, v) => MapEntry(k, v as String));
      return _muyassar![key];
    } catch (_) {
      return null;
    }
  }

  Future<String?> _ibnKathir(int surah, int ayah) async {
    final key = 'tafsir_ibnkathir_${surah}_$ayah';
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(key);
    if (cached != null && cached.isNotEmpty) return cached;
    try {
      final response = await http
          .get(Uri.parse('$_base/$_resourceId/by_ayah/$surah:$ayah'))
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return null;
      final body =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final raw = (body['tafsir'] as Map<String, dynamic>)['text'] as String?;
      if (raw == null) return null;
      final plain = _plain(raw);
      if (plain.isEmpty) return null;
      await prefs.setString(key, plain);
      return plain;
    } catch (_) {
      return null;
    }
  }

  /// The API returns HTML; the app renders text, so the tags go.
  String _plain(String html) {
    var text = html
        .replaceAll(RegExp(r'<h[1-6][^>]*>'), '\n\n')
        .replaceAll(RegExp(r'</h[1-6]>'), '\n')
        .replaceAll(RegExp(r'<br\s*/?>'), '\n')
        .replaceAll(RegExp(r'</p>'), '\n\n')
        .replaceAll(RegExp(r'<[^>]+>'), ' ')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'");
    text = text.replaceAll(RegExp(r'[ \t]+'), ' ');
    text = text.replaceAll(RegExp(r'\n{3,}'), '\n\n');
    return text.trim();
  }
}
