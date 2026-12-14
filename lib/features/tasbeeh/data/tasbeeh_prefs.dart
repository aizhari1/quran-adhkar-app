import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A dhikr the reader added themselves. It is kept apart from the bundled ones
/// so an app update never overwrites what they wrote.
class CustomDhikr {
  const CustomDhikr({required this.text, this.target = 33});

  final String text;
  final int target;

  Map<String, dynamic> toJson() => {'text': text, 'target': target};

  factory CustomDhikr.fromJson(Map<String, dynamic> j) => CustomDhikr(
        text: j['text'] as String? ?? '',
        target: j['target'] as int? ?? 33,
      );
}

class TasbeehSnapshot {
  final String name;
  final String nameArabic;
  final int count;
  final int target;

  /// Every tap ever, and today's share of them. The day key is stored so a
  /// session that runs past midnight starts the day's count again instead of
  /// carrying yesterday's number into it.
  final int total;
  final String dayKey;
  final int dayCount;
  final List<CustomDhikr> custom;

  const TasbeehSnapshot({
    required this.name,
    required this.nameArabic,
    required this.count,
    required this.target,
    this.total = 0,
    this.dayKey = '',
    this.dayCount = 0,
    this.custom = const [],
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'nameArabic': nameArabic,
        'count': count,
        'target': target,
        'total': total,
        'dayKey': dayKey,
        'dayCount': dayCount,
        'custom': [for (final c in custom) c.toJson()],
      };

  factory TasbeehSnapshot.fromJson(Map<String, dynamic> j) => TasbeehSnapshot(
        name: j['name'] as String? ?? 'سبحان الله',
        nameArabic: j['nameArabic'] as String? ?? 'سُبْحَانَ ٱللَّهِ',
        count: j['count'] as int? ?? 0,
        target: j['target'] as int? ?? 33,
        total: j['total'] as int? ?? 0,
        dayKey: j['dayKey'] as String? ?? '',
        dayCount: j['dayCount'] as int? ?? 0,
        custom: [
          for (final item in (j['custom'] as List<dynamic>? ?? const []))
            CustomDhikr.fromJson(item as Map<String, dynamic>),
        ],
      );
}

class TasbeehPrefs {
  static const _key = 'tasbeeh_current';

  Future<TasbeehSnapshot?> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_key);
    if (raw == null) return null;
    try {
      return TasbeehSnapshot.fromJson(
          jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> save(TasbeehSnapshot s) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, jsonEncode(s.toJson()));
  }
}

final tasbeehPrefsProvider = Provider<TasbeehPrefs>((ref) => TasbeehPrefs());
