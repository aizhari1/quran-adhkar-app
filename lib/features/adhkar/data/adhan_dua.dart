import 'dart:convert';

import 'package:flutter/services.dart';

/// The dua said after the adhan, taken from the adhkar the app already ships
/// (the «أذكار الآذان» section), never typed from memory.
///
/// It is found by its own opening words rather than by a hard-coded index, so a
/// reordering of the dataset cannot silently put a different dhikr on the adhan
/// screen.
Future<String?> postAdhanDua() async {
  try {
    final raw = await rootBundle.loadString('assets/adhkar/adhkar.json');
    final json = jsonDecode(raw) as Map<String, dynamic>;
    final other = json['other'] as List<dynamic>;
    for (final section in other) {
      final map = section as Map<String, dynamic>;
      final title = _plain((map['title'] as String?) ?? '');
      if (!title.contains('ذان')) continue;
      for (final item in map['items'] as List<dynamic>) {
        final text = (item as List<dynamic>).first as String;
        if (_plain(text).contains('رب هذه الدعوة')) return _duaOnly(text);
      }
    }
  } catch (_) {}
  return null;
}

/// The text without its diacritics or its tatweel, so a search does not depend
/// on how the vowels were written.
String _plain(String value) => value
    .replaceAll(RegExp(r'[\u064B-\u0652\u0670\u0640]'), '')
    .replaceAll('\u0622', '\u0627')
    .replaceAll('\u0623', '\u0627')
    .replaceAll('\u0625', '\u0627');

/// The dataset writes a dhikr as an instruction plus the words: «يَقُولُ:
/// ((...))». The card shows the words, so the wrapper is dropped and nothing
/// inside the dua is touched.
String _duaOnly(String text) {
  var out = text.trim();
  final open = out.indexOf('((');
  final close = out.lastIndexOf('))');
  if (open >= 0 && close > open) out = out.substring(open + 2, close).trim();
  return out;
}
