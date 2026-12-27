import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../kutub/data/hadith_fields.dart';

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
  const HadithBody({super.key, required this.text, this.onNarrator});

  final String text;

  /// Called with a name when the reader taps one in the chain. The chain is a
  /// list of men and each has an entry in تقريب التهذيب; without this the page
  /// names a narrator and leaves him nowhere to go.
  final void Function(String name)? onNarrator;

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
            child: _ChainText(
              text: lead,
              style: _style(17.5, AppColors.textSecondary),
              onNarrator: onNarrator,
            ),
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

/// The chain, with each name a finger can land on.
///
/// The words are the source's own, at the same size and colour: only the ones
/// the app reads as a narrator's name answer to a tap, and the reader sees the
/// page rather than a row of links.
class _ChainText extends StatefulWidget {
  const _ChainText({
    required this.text,
    required this.style,
    this.onNarrator,
  });

  final String text;
  final TextStyle style;
  final void Function(String name)? onNarrator;

  @override
  State<_ChainText> createState() => _ChainTextState();
}

class _ChainTextState extends State<_ChainText> {
  final List<TapGestureRecognizer> _recognizers = [];

  @override
  void dispose() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
    final onNarrator = widget.onNarrator;
    if (onNarrator == null) {
      return Text(widget.text,
          textAlign: TextAlign.justify, style: widget.style);
    }
    final spans = <InlineSpan>[];
    var at = 0;
    for (final found in chainNarrators(widget.text)) {
      if (found.start < at) continue;
      if (found.start > at) {
        spans.add(TextSpan(text: widget.text.substring(at, found.start)));
      }
      final recognizer = TapGestureRecognizer()
        ..onTap = () => onNarrator(found.name);
      _recognizers.add(recognizer);
      spans.add(TextSpan(
        text: widget.text.substring(found.start, found.end),
        recognizer: recognizer,
      ));
      at = found.end;
    }
    if (at < widget.text.length) {
      spans.add(TextSpan(text: widget.text.substring(at)));
    }
    return Text.rich(
      TextSpan(children: spans),
      textAlign: TextAlign.justify,
      style: widget.style,
    );
  }
}
