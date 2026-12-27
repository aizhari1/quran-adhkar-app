import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

/// A narration cut where its own punctuation cuts it: what leads up to the
/// quoted words, the quoted words, and what follows them.
///
/// Nothing is added, removed or reordered. `lead + body + tail` is always the
/// source's text, character for character.
class HadithParts {
  const HadithParts(this.lead, this.body, this.tail, {required this.quoted});

  final String lead;
  final String body;
  final String tail;

  /// Whether the source marked the words with quotes. Without the marks the
  /// text is shown as one body, because guessing where the matn starts would be
  /// the app deciding what the Prophet ﷺ said.
  final bool quoted;
}

const _marks = [('"', '"'), ('«', '»'), ('((', '))')];

/// Anything shorter between the marks is a quoted word, not a matn.
const _shortest = 20;

HadithParts splitHadith(String text) {
  var open = -1;
  var close = -1;
  for (final (start, end) in _marks) {
    final a = text.indexOf(start);
    if (a < 0 || (open >= 0 && a >= open)) continue;
    final b = text.lastIndexOf(end);
    if (b - a < _shortest) continue;
    open = a;
    close = b + end.length;
  }
  if (open >= 0) {
    return HadithParts(text.substring(0, open), text.substring(open, close),
        text.substring(close),
        quoted: true);
  }

  // No marks: only the takhrij, which the text names itself, is set apart.
  final found = RegExp('رَوَاهُ|رواه').allMatches(text).toList();
  final takhrij = found.isEmpty ? -1 : found.last.start;
  if (takhrij > text.length ~/ 3) {
    return HadithParts(
        '', text.substring(0, takhrij), text.substring(takhrij),
        quoted: false);
  }
  return HadithParts('', text, '', quoted: false);
}

/// The narration set for reading: the chain quiet, the quoted words large on
/// their own card, the takhrij small beneath.
class HadithBody extends StatelessWidget {
  const HadithBody({super.key, required this.text});

  final String text;

  TextStyle _style(double size, Color color) => TextStyle(
      fontFamily: AppTypography.classicArabic,
      fontSize: size,
      height: 2.0,
      color: color);

  @override
  Widget build(BuildContext context) {
    final parts = splitHadith(text);
    final lead = parts.lead.trim();
    final tail = parts.tail.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (lead.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(lead,
                textAlign: TextAlign.justify,
                style: _style(17.5, AppColors.textSecondary)),
          ),
          const SizedBox(height: 14),
        ],
        Container(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
          decoration: BoxDecoration(
            color: AppColors.cardDark,
            boxShadow: AppColors.cardShadow,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 34,
                  height: 3,
                  decoration: BoxDecoration(
                    color: AppColors.mutedGold,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(parts.body.trim(),
                  textAlign: TextAlign.justify,
                  style: _style(22, AppColors.textPrimary)),
            ],
          ),
        ),
        // A lone full stop after the closing mark is not worth a line.
        if (tail.length > 2) ...[
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(tail.replaceFirst(RegExp(r'^[.،]\s*'), ''),
                textAlign: TextAlign.justify,
                style: _style(16, AppColors.textSecondary)),
          ),
        ],
      ],
    );
  }
}
