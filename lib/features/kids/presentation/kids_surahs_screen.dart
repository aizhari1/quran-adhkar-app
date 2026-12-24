import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/back_text_button.dart';
import '../data/kids_repository.dart';

/// قصار السور: the app's own mushaf text with the الميسر tafsir under each verse,
/// the same text and the same tafsir the rest of the app shows.
class KidsSurahsScreen extends ConsumerWidget {
  const KidsSurahsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(kidsSurahsProvider);
    return Scaffold(
      appBar: AppBar(
        leadingWidth: 96,
        leading: const BackTextButton(),
        title: const Text('قصار السور'),
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => const Center(child: Text('تعذّر التحميل')),
        data: (surahs) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            for (final surah in surahs) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                decoration: BoxDecoration(
                  color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.glassBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text(
                          surah.name,
                          style: TextStyle(
                              fontFamily: AppTypography.arabicUiFontFamily,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.mutedGold),
                        ),
                        const Spacer(),
                        Text(
                          '${arabicDigits(surah.verses.length)} آيات',
                          style: TextStyle(
                              fontFamily: AppTypography.arabicUiFontFamily,
                              fontSize: 11.5,
                              color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    for (final verse in surah.verses) ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            margin: const EdgeInsets.only(top: 8, left: 8),
                            width: 22,
                            height: 22,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.badgeFill,
                              border: Border.all(color: AppColors.badgeBorder),
                            ),
                            child: Text(
                              arabicDigits(verse.ayah),
                              style: TextStyle(
                                  fontFamily: AppTypography.arabicUiFontFamily,
                                  fontSize: 10.5,
                                  color: AppColors.badgeInk),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  verse.text,
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                      fontFamily: AppTypography.quranFontFamily,
                                      fontSize: 22,
                                      height: 1.9,
                                      color: AppColors.textPrimary),
                                ),
                                if (verse.tafsir.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    verse.tafsir,
                                    textAlign: TextAlign.right,
                                    style: TextStyle(
                                        fontFamily:
                                            AppTypography.arabicUiFontFamily,
                                        fontSize: 12,
                                        height: 1.8,
                                        color: AppColors.textSecondary),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                ),
              ),
            ],
            Text(
              'النصّ من مصحف التطبيق، والتفسير الميسر تحت كل آية.',
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 11.5,
                  height: 1.8,
                  color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
