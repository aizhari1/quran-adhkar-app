import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// What the user does with an ayah once the user has read it: confirms it, or puts it off
/// to come back to. Both are kept on the device so they survive a restart.
class AyahActions {
  static const _deferredKey = 'ayah_deferred';

  static String _readKey(int surah, int ayah) => 'ayah_read_$surah:$ayah';

  Future<bool> isRead(int surah, int ayah) async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_readKey(surah, ayah)) != null;
  }

  Future<void> markRead(int surah, int ayah) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
        _readKey(surah, ayah), DateTime.now().toIso8601String());
    // A read ayah is no longer owed, so it leaves the deferred list.
    await _remove(p, surah, ayah);
  }

  Future<void> unmarkRead(int surah, int ayah) async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_readKey(surah, ayah));
  }

  /// Puts the ayah off to a later day. It is not dropped: it stays at the head
  /// of the queue and comes back the next time the screen opens without being
  /// told which ayah to show.
  Future<void> defer(int surah, int ayah) async {
    final p = await SharedPreferences.getInstance();
    final list = _decode(p.getString(_deferredKey))
      ..removeWhere((e) => e['s'] == surah && e['a'] == ayah);
    list.add({
      's': surah,
      'a': ayah,
      'at': DateTime.now().toIso8601String(),
    });
    await p.setString(_deferredKey, jsonEncode(list));
  }

  /// The oldest ayah the user put off and has not read since, or null.
  Future<(int, int)?> nextDeferred() async {
    final p = await SharedPreferences.getInstance();
    final list = _decode(p.getString(_deferredKey));
    for (final item in list) {
      final s = item['s'];
      final a = item['a'];
      if (s is! int || a is! int) continue;
      if (await isRead(s, a)) continue;
      return (s, a);
    }
    return null;
  }

  Future<int> deferredCount() async {
    final p = await SharedPreferences.getInstance();
    final list = _decode(p.getString(_deferredKey));
    var n = 0;
    for (final item in list) {
      final s = item['s'];
      final a = item['a'];
      if (s is! int || a is! int) continue;
      if (!await isRead(s, a)) n++;
    }
    return n;
  }

  Future<void> _remove(SharedPreferences p, int surah, int ayah) async {
    final list = _decode(p.getString(_deferredKey))
      ..removeWhere((e) => e['s'] == surah && e['a'] == ayah);
    await p.setString(_deferredKey, jsonEncode(list));
  }

  static List<Map<String, dynamic>> _decode(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw);
      if (list is! List) return [];
      return [
        for (final item in list)
          if (item is Map<String, dynamic>) item,
      ];
    } catch (_) {
      return [];
    }
  }
}
