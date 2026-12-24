import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../data/kids_repository.dart';
import '../../../core/widgets/back_text_button.dart';

/// One story, one scene at a time.
///
/// A page is the Quran's own verses in mushaf order, the الميسر tafsir under
/// them, and the surah and ayah numbers. Nothing is written between the verses:
/// the app frames them and adds no sentence of its own about the religion, and
/// no prophet is drawn or described beyond the words on the page.
class KidsStoryScreen extends ConsumerStatefulWidget {
  const KidsStoryScreen({super.key, required this.id, this.initialPage = 0});

  final String id;

  /// Where the page opens; the reader always starts at the first scene, and a
  /// test uses this to photograph a later one.
  final int initialPage;

  @override
  ConsumerState<KidsStoryScreen> createState() => _KidsStoryScreenState();
}

class _KidsStoryScreenState extends ConsumerState<KidsStoryScreen> {
  late int _at = widget.initialPage;

  @override
  Widget build(BuildContext context) {
    final stories = ref.watch(kidsStoriesProvider).valueOrNull;
    final title = stories
            ?.where((s) => s.id == widget.id)
            .map((s) => s.title)
            .firstOrNull ??
        'قصة';
    final async = ref.watch(kidsScenesProvider(widget.id));
    return Scaffold(
      appBar: AppBar(
        leadingWidth: 96,
        leading: const BackTextButton(),
        title: Text(title),
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => const Center(child: Text('تعذّر التحميل')),
        data: (scenes) {
          if (scenes.isEmpty) {
            return const Center(child: Text('لا مشاهد'));
          }
          final at = _at.clamp(0, scenes.length - 1);
          return Column(
            children: [
              Expanded(
                child: _ScenePage(
                  // A new page starts at the largest size and fits itself.
                  key: ValueKey('${widget.id}-$at'),
                  scene: scenes[at],
                  at: at,
                  count: scenes.length,
                ),
              ),
              SafeArea(
                key: const ValueKey('story-nav'),
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                  child: Row(
                    children: [
                      if (at > 0)
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => setState(() => _at = at - 1),
                            icon: const Icon(Icons.chevron_left, size: 18),
                            label: const Text('السابق'),
                          ),
                        ),
                      if (at > 0 && at < scenes.length - 1)
                        const SizedBox(width: 10),
                      if (at < scenes.length - 1)
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => setState(() => _at = at + 1),
                            icon: const Icon(Icons.chevron_right, size: 18),
                            label: const Text('التالي'),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// One page of a story, fitted to the screen it is shown on.
///
/// The page is a page, not a scroll: it takes the largest size between 25 and a
/// floor of 17 at which its last tafsir control is above the bottom edge. The
/// size is chosen by measuring the text the way the renderer will draw it, in
/// one pass, so the same page always comes out the same. A page whose last verse
/// is half cut is a page that hides what it holds, and a reader who does not know
/// to scroll never finds it; if a scene does not fit at the floor it is split
/// into two pages in the story data, not squeezed onto one.
class _ScenePage extends StatelessWidget {
  const _ScenePage({
    super.key,
    required this.scene,
    required this.at,
    required this.count,
  });

  final KidsScene scene;
  final int at;
  final int count;

  static const double kTop = 25;
  static const double kFloor = 17;

  /// Heights that are not text: the header rule, the tafsir control, the gaps.
  static const double _headerFixed = 10 + 1 + 14;
  static const double _rule = 6 + 1 + 18;
  static const double _tafsirControl = 48;

  double _text(String text, double size, double width,
      {double height = 1.9, String? family, FontWeight? weight}) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: family ?? AppTypography.arabicUiFontFamily,
          fontSize: size,
          height: height,
          fontWeight: weight,
          color: AppColors.textPrimary,
        ),
      ),
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
      locale: const Locale('ar'),
    )..layout(maxWidth: width);
    final h = painter.height;
    painter.dispose();
    return h;
  }

  /// The height the page would take at `size`, measured, not estimated.
  double _heightAt(double size, double width) {
    var total = _headerFixed;
    total += _text('${at + 1} من $count', 11.5, width, height: 1.5);
    if (scene.line.isNotEmpty) {
      total += _text(scene.line, 14, width, height: 1.9) + 16;
    }
    for (var i = 0; i < scene.verses.length; i++) {
      if (i > 0) total += _rule;
      total += _text(scene.verses[i].text, size, width,
          height: 2.0, family: AppTypography.quranFontFamily);
      total += 8;
      total += _text('${scene.surahName} ${arabicDigits(scene.verses[i].ayah)}',
          11, width, height: 1.5);
      total += 8;
      if (scene.verses[i].tafsir.isNotEmpty) total += _tafsirControl;
      total += 14;
    }
    if (at == 0) {
      total += _text('الآية بنصّ المصحف، والتفسير الميسر خلف زرّه.', 11, width);
    }
    total += 20;
    return total;
  }

  double _size(double width, double height) {
    for (var s = kTop; s > kFloor; s -= 1) {
      if (_heightAt(s, width) <= height) return s;
    }
    return kFloor;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          const padH = 22.0, padTop = 16.0, padBottom = 10.0;
          final width = constraints.maxWidth - padH * 2;
          final available = constraints.maxHeight - padTop - padBottom;
          final size = _size(width, available);
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(padH, padTop, padH, padBottom),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(
                      '${arabicDigits(at + 1)} من ${arabicDigits(count)}',
                      style: TextStyle(
                          fontFamily: AppTypography.arabicUiFontFamily,
                          fontSize: 11.5,
                          color: AppColors.mutedGold),
                    ),
                    const Spacer(),
                    Text(
                      scene.surahName,
                      style: TextStyle(
                          fontFamily: AppTypography.arabicUiFontFamily,
                          fontSize: 11.5,
                          color: AppColors.textSecondary),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(height: 1, color: AppColors.glassBorder),
                if (scene.line.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    scene.line,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 14,
                        height: 1.9,
                        color: AppColors.textSecondary),
                  ),
                ],
                const SizedBox(height: 16),
                for (var i = 0; i < scene.verses.length; i++) ...[
                  if (i > 0) const _VerseRule(),
                  Text(
                    scene.verses[i].text,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: AppTypography.quranFontFamily,
                        fontSize: size,
                        height: 2.0,
                        color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${scene.surahName} ${arabicDigits(scene.verses[i].ayah)}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 11,
                        color: AppColors.mutedGold),
                  ),
                  const SizedBox(height: 8),
                  if (scene.verses[i].tafsir.isNotEmpty)
                    _Tafsir(text: scene.verses[i].tafsir),
                  const SizedBox(height: 14),
                ],
                // Said once, at the start of the story: by the seventh page it is
                // furniture, and the reader has already learned it.
                if (at == 0)
                  Text(
                    'الآية بنصّ المصحف، والتفسير الميسر خلف زرّه.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 11,
                        color: AppColors.textSecondary),
                  ),
              ],
            ),
          );
        },
      );
}

/// Where one ayah ends and the next begins.
///
/// Two verses of a page run together without it: the reference line and the
/// tafsir control are small print about the verse above, and at a glance the
/// page reads as one passage. The rule is the same hairline the page uses under
/// its counter, so it adds a boundary and no ornament.
class _VerseRule extends StatelessWidget {
  const _VerseRule();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(26, 6, 26, 18),
        child: Container(
          key: const ValueKey('verse-rule'),
          height: 1,
          color: AppColors.glassBorder,
        ),
      );
}

/// The tafsir, behind a tap.
///
/// The verse leads the page and the commentary waits to be asked for: the
/// الميسر is written for adults, and a child meeting the ayah first is the point
/// of the page.
class _Tafsir extends StatefulWidget {
  const _Tafsir({required this.text});

  final String text;

  @override
  State<_Tafsir> createState() => _TafsirState();
}

class _TafsirState extends State<_Tafsir> {
  bool _open = false;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.center,
            child: TextButton.icon(
              onPressed: () => setState(() => _open = !_open),
              icon: Icon(_open ? Icons.expand_less : Icons.expand_more, size: 18),
              label: Text(_open ? 'إخفاء التفسير' : 'التفسير'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.mutedGold,
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),
          if (_open)
            Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              decoration: BoxDecoration(
                color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.glassBorder),
              ),
              child: Text(
                widget.text,
                textAlign: TextAlign.right,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 13,
                    height: 1.9,
                    color: AppColors.textSecondary),
              ),
            ),
        ],
      );
}
