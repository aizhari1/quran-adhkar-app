import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One dhikr, cut from a narration that ships in the app, with the number that
/// narration itself gives. Nothing here is written by the app.
class DhikrEntry {
  const DhikrEntry({
    required this.id,
    required this.text,
    required this.target,
    required this.book,
    required this.bookName,
    required this.number,
    required this.label,
    required this.short,
  });

  final String id;
  final String text;
  final int target;
  final String book;
  final String bookName;
  final String number;
  final String label;

  /// The label that fits in a chip.
  final String short;
}

const String kDhikrAsset = 'assets/dhikr/dhikr.json';

List<DhikrEntry> parseDhikr(String raw) {
  final map = jsonDecode(raw) as Map<String, dynamic>;
  return [
    for (final e in (map['entries'] as List<dynamic>))
      DhikrEntry(
        id: (e as Map<String, dynamic>)['id'] as String,
        text: e['text'] as String,
        target: e['target'] as int,
        book: e['book'] as String,
        bookName: e['bookName'] as String,
        number: '${e['number']}',
        label: e['label'] as String,
        short: (e['short'] as String?) ?? e['label'] as String,
      ),
  ];
}

/// The bundle read is given a deadline: an asset that cannot be read must fail
/// the screen with something the user can act on, not leave it spinning for ever.
const Duration kDhikrLoadTimeout = Duration(seconds: 12);

final dhikrEntriesProvider = FutureProvider<List<DhikrEntry>>((ref) async {
  final raw = await rootBundle
      .loadString(kDhikrAsset)
      .timeout(kDhikrLoadTimeout);
  return parseDhikr(raw);
});

/// The counter's state, kept in the same store the home-screen widget reads.
class DhikrState {
  const DhikrState({
    required this.entryId,
    required this.count,
    required this.target,
    required this.text,
    required this.day,
  });

  final String entryId;
  final int count;
  final int target;
  final String text;
  final String day;

  DhikrState copyWith({int? count, String? entryId, int? target, String? text}) =>
      DhikrState(
        entryId: entryId ?? this.entryId,
        count: count ?? this.count,
        target: target ?? this.target,
        text: text ?? this.text,
        day: day,
      );
}

/// Keys are the ones the widget provider reads in Kotlin: shared_preferences
/// stores them as `flutter.<name>`.
class DhikrStore {
  static const kEntry = 'dhikr_entry';
  static const kCount = 'dhikr_count';
  static const kTarget = 'dhikr_target';
  static const kText = 'dhikr_text';
  static const kDay = 'dhikr_day';

  static String today() => DateTime.now().toIso8601String().substring(0, 10);

  Future<DhikrState> load(List<DhikrEntry> entries) async {
    final p = await SharedPreferences.getInstance();
    // The widget counts from the native side, behind the cache's back.
    await p.reload();
    final day = p.getString(kDay);
    final entryId = p.getString(kEntry) ?? entries.first.id;
    final known = entries.any((e) => e.id == entryId);
    final entry = entries.firstWhere((e) => e.id == entryId,
        orElse: () => entries.first);
    // A dhikr the user deleted must not hand its count to whichever entry takes its
    // place: the store starts again at zero for the one now selected.
    if (day != today() || !known) {
      await _write(p, entry, 0);
      return DhikrState(
          entryId: entry.id, count: 0, target: entry.target, text: entry.text, day: today());
    }
    return DhikrState(
      entryId: entry.id,
      count: p.getInt(kCount) ?? 0,
      target: p.getInt(kTarget) ?? entry.target,
      text: p.getString(kText) ?? entry.text,
      day: today(),
    );
  }

  Future<DhikrState> select(DhikrEntry entry) async {
    final p = await SharedPreferences.getInstance();
    await _write(p, entry, 0);
    return DhikrState(
        entryId: entry.id, count: 0, target: entry.target, text: entry.text, day: today());
  }

  Future<DhikrState> bump(DhikrState state, int by) async {
    final p = await SharedPreferences.getInstance();
    final next = (state.count + by).clamp(0, state.target);
    await p.setInt(kCount, next);
    syncWidget();
    return state.copyWith(count: next);
  }

  /// The home-screen card draws from the same store; ask it to redraw.
  /// Fire and forget: a redraw request must never hold up the counter.
  void syncWidget() {
    const MethodChannel('athkar/dhikr_widget')
        .invokeMethod<void>('refresh')
        .then((_) {}, onError: (_) {});
  }

  Future<DhikrState> reset(DhikrState state) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt(kCount, 0);
    syncWidget();
    return state.copyWith(count: 0);
  }

  Future<void> _write(SharedPreferences p, DhikrEntry entry, int count) async {
    await p.setString(kEntry, entry.id);
    await p.setInt(kTarget, entry.target);
    await p.setString(kText, entry.text);
    await p.setInt(kCount, count);
    await p.setString(kDay, today());
    syncWidget();
  }
}

final dhikrStoreProvider = Provider<DhikrStore>((ref) => DhikrStore());

/// A dhikr written by hand: any words, any number.
///
/// They live in the same store as everything else and are handed back as
/// [DhikrEntry] with a `custom` book, so the list, the counter and the widget
/// treat them exactly like the ones that came with the app — the only
/// difference is that these can be edited and deleted, and the built-in ones
/// cannot, because their words and numbers are a narration's, not ours.
class CustomDhikrStore {
  static const kCustom = 'dhikr_custom';

  Future<List<DhikrEntry>> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(kCustom);
    if (raw == null || raw.trim().isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return [
        for (final item in list)
          if (item is Map<String, dynamic>) _entry(item),
      ];
    } catch (_) {
      return const [];
    }
  }

  static DhikrEntry _entry(Map<String, dynamic> map) {
    final text = (map['text'] as String? ?? '').trim();
    final target = (map['target'] as num?)?.toInt() ?? 0;
    return DhikrEntry(
      id: (map['id'] as String?) ?? 'custom_${text.hashCode}',
      text: text,
      target: target <= 0 ? 33 : target,
      book: 'custom',
      bookName: 'ذكر كتبته انت',
      number: '',
      label: text,
      short: text.length > 24 ? '${text.substring(0, 24)}…' : text,
    );
  }

  Future<DhikrEntry> add({required String text, required int target}) async {
    final p = await SharedPreferences.getInstance();
    final list = await _raw(p);
    final entry = _entry({
      'id': 'custom_${DateTime.now().microsecondsSinceEpoch}',
      'text': text.trim(),
      'target': target,
    });
    list.add({'id': entry.id, 'text': entry.text, 'target': entry.target});
    await p.setString(kCustom, jsonEncode(list));
    return entry;
  }

  Future<DhikrEntry> update(String id,
      {required String text, required int target}) async {
    final p = await SharedPreferences.getInstance();
    final list = await _raw(p);
    for (var i = 0; i < list.length; i++) {
      if (list[i]['id'] == id) {
        list[i] = {'id': id, 'text': text.trim(), 'target': target};
        break;
      }
    }
    await p.setString(kCustom, jsonEncode(list));
    return _entry({'id': id, 'text': text, 'target': target});
  }

  Future<void> remove(String id) async {
    final p = await SharedPreferences.getInstance();
    final list = await _raw(p);
    list.removeWhere((item) => item['id'] == id);
    await p.setString(kCustom, jsonEncode(list));
  }

  Future<List<Map<String, dynamic>>> _raw(SharedPreferences p) async {
    final raw = p.getString(kCustom);
    if (raw == null || raw.trim().isEmpty) return <Map<String, dynamic>>[];
    try {
      return [
        for (final item in jsonDecode(raw) as List<dynamic>)
          if (item is Map<String, dynamic>)
            {'id': item['id'], 'text': item['text'], 'target': item['target']},
      ];
    } catch (_) {
      return <Map<String, dynamic>>[];
    }
  }
}

final customDhikrStoreProvider =
    Provider<CustomDhikrStore>((ref) => CustomDhikrStore());
