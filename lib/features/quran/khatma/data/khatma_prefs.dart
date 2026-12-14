import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class KhatmaPrefs {
  static const _key = 'khatma_plans';
  static const _historyKey = 'khatma_history';

  Future<List<Map<String, dynamic>>> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_key);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  Future<void> save(List<Map<String, dynamic>> plans) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, jsonEncode(plans));
  }

  /// Every khatma that was finished, oldest first. Kept apart from the plans so
  /// deleting a finished plan does not erase that it happened.
  Future<List<Map<String, dynamic>>> loadHistory() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_historyKey);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List<dynamic>).cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  Future<void> addHistory(Map<String, dynamic> entry) async {
    final p = await SharedPreferences.getInstance();
    final list = await loadHistory();
    list.add(entry);
    await p.setString(_historyKey, jsonEncode(list));
  }




}

final khatmaPrefsProvider = Provider<KhatmaPrefs>((ref) => KhatmaPrefs());
