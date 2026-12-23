import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/format/arabic_numbers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../data/ayah_map.dart';
import '../../data/quran_pages.dart';
import '../../data/surah_metadata.dart';
import '../../presentation/tafsir_sheet.dart';

/// The four things an ayah on the printed page can do.
///
/// It comes up over the page and goes away again, leaving the reader on the
/// same page in the same place: play from this ayah, its tafsir, copy, share.
class AyahActionsSheet extends ConsumerWidget {
  const AyahActionsSheet({super.key, required this.target});

  final AyahRef target;

  static Future<void> show(BuildContext context, AyahRef target) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.cardDark,
      showDragHandle: true,
      builder: (_) => AyahActionsSheet(target: target),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final surahName = surahByNumber(target.surah).nameArabic;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
        child: FutureBuilder<String>(
          future: ayahText(ref, target),
          builder: (context, snap) {
            final text = snap.data ?? '';
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$surahName · ${arabicDigits(target.ayah)}',
                    style: AppTypography.titleLarge),
                if (text.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    text,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    textDirection: TextDirection.rtl,
                    style: AppTypography.quranVerse(fontSize: 19),
                  ),
                ],
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        context.push(
                            '/ayah?surah=${target.surah}&ayah=${target.ayah}&play=1');
                      },
                      icon: const Icon(Icons.play_arrow, size: 18),
                      label: const Text('شغّل من هنا'),
                    ),
                    OutlinedButton.icon(
                      onPressed: text.isEmpty
                          ? null
                          : () {
                              Navigator.pop(context);
                              showModalBottomSheet<void>(
                                context: context,
                                isScrollControlled: true,
                                backgroundColor: AppColors.cardDark,
                                builder: (_) => TafsirSheet(
                                  surah: target.surah,
                                  ayah: target.ayah,
                                  ayahText: text,
                                  surahName: surahName,
                                ),
                              );
                            },
                      icon: const Icon(Icons.menu_book_outlined, size: 18),
                      label: const Text('التفسير'),
                    ),
                    OutlinedButton.icon(
                      onPressed: text.isEmpty
                          ? null
                          : () async {
                              await Clipboard.setData(ClipboardData(text: text));
                              if (!context.mounted) return;
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('اتنسخت')),
                              );
                            },
                      icon: const Icon(Icons.copy_all_outlined, size: 18),
                      label: const Text('انسخ'),
                    ),
                    OutlinedButton.icon(
                      onPressed: text.isEmpty
                          ? null
                          : () async {
                              Navigator.pop(context);
                              await SharePlus.instance.share(ShareParams(
                                text:
                                    '$text\n\n$surahName ${arabicDigits(target.ayah)}',
                              ));
                            },
                      icon: const Icon(Icons.ios_share, size: 18),
                      label: const Text('شارك'),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The ayah's own text, from the mushaf data the app already carries.
Future<String> ayahText(WidgetRef ref, AyahRef target) async {
  final pages = await ref.read(mushafProvider.future);
  for (final page in pages) {
    for (final entry in (page as List)) {
      final e = entry as List;
      if ((e[0] as num).toInt() == target.surah &&
          (e[1] as num).toInt() == target.ayah) {
        return e[2] as String;
      }
    }
  }
  return '';
}

/// A line that carries more than one ayah does not guess which was meant.
///
/// It offers them instead, two or three at most, each with its first words, and
/// the reader's pick goes on to the same actions sheet. The tap lands on the
/// right line; which ayah on that line is the reader's to say.
class AyahLineChoiceSheet extends ConsumerWidget {
  const AyahLineChoiceSheet({super.key, required this.candidates});

  final List<AyahRef> candidates;

  static Future<AyahRef?> show(BuildContext context, List<AyahRef> candidates) {
    return showModalBottomSheet<AyahRef>(
      context: context,
      backgroundColor: AppColors.cardDark,
      showDragHandle: true,
      builder: (_) => AyahLineChoiceSheet(candidates: candidates),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('السطر فيه ${arabicDigits(candidates.length)} آيات، اختار',
                style: AppTypography.titleLarge),
            const SizedBox(height: 6),
            ...candidates.map(
              (a) => FutureBuilder<String>(
                future: ayahText(ref, a),
                builder: (context, snap) {
                  final text = snap.data ?? '';
                  final name = surahByNumber(a.surah).nameArabic;
                  return InkWell(
                    onTap: () => Navigator.pop(context, a),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('$name · ${arabicDigits(a.ayah)}',
                              style: TextStyle(
                                  color: AppColors.mutedGold,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13)),
                          if (text.isNotEmpty)
                            Text(
                              text,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textDirection: TextDirection.rtl,
                              style: AppTypography.quranVerse(fontSize: 17),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
