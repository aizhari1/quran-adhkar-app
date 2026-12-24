import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format/arabic_numbers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/surah_metadata.dart';
import '../../../../core/widgets/back_text_button.dart';
import '../data/surah_reciters.dart';

/// One reciter's mushaf: the 114 surahs by name, each opening the player.
class ReciterSurahsScreen extends StatelessWidget {
  const ReciterSurahsScreen({super.key, required this.reciterId});

  final String reciterId;

  @override
  Widget build(BuildContext context) {
    final reciter = surahReciterById(reciterId);
    if (reciter == null) {
      return Scaffold(
        appBar: AppBar(
          leadingWidth: 96,
          leading: const BackTextButton(),
          title: const Text('القراء'),
        ),
        body: const Center(child: Text('لا يوجد هذا القارئ')),
      );
    }
    return Scaffold(
      appBar: AppBar(
        leadingWidth: 96,
        leading: const BackTextButton(),
        title: Text(reciter.name),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        itemCount: 114,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, i) {
          final surah = surahByNumber(i + 1);
          return Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => context
                  .push('/quran/reciters/${reciter.id}/${surah.number}'),
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                decoration: BoxDecoration(
                  color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.glassBorder),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 34,
                      child: Text(
                        arabicDigits(surah.number),
                        style: TextStyle(
                            fontFamily: AppTypography.arabicUiFontFamily,
                            fontSize: 12,
                            color: AppColors.mutedGold),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        surah.nameArabic,
                        style: TextStyle(
                            fontFamily: AppTypography.arabicUiFontFamily,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary),
                      ),
                    ),
                    Text(
                      '${arabicDigits(surah.ayahCount)} آية',
                      style: TextStyle(
                          fontFamily: AppTypography.arabicUiFontFamily,
                          fontSize: 11.5,
                          color: AppColors.textSecondary),
                    ),
                    const SizedBox(width: 6),
                    Icon(Icons.play_arrow_rounded,
                        size: 20, color: AppColors.mutedGold),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
