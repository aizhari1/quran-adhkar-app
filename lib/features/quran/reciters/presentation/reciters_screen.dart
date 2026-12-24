import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format/arabic_numbers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/back_text_button.dart';
import '../data/surah_reciters.dart';

/// القراء: the four recitations, each a whole mushaf, streamed surah by surah.
class RecitersScreen extends StatelessWidget {
  const RecitersScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          leadingWidth: 96,
          leading: const BackTextButton(),
          title: const Text('القراء'),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            Text(
              'أربع تلاوات كاملة، سورةً سورة، تُسمع من مكتبة MP3Quran من غير تحميل.',
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 12,
                  height: 1.8,
                  color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
            for (final reciter in kSurahReciters) ...[
              _ReciterRow(
                reciter: reciter,
                onTap: () => context.push('/quran/reciters/${reciter.id}'),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      );
}

class _ReciterRow extends StatelessWidget {
  const _ReciterRow({required this.reciter, required this.onTap});

  final SurahReciter reciter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            decoration: BoxDecoration(
              color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.glassBorder),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        reciter.name,
                        style: TextStyle(
                            fontFamily: AppTypography.arabicUiFontFamily,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${reciter.style} · ${arabicDigits(114)} سورة',
                        style: TextStyle(
                            fontFamily: AppTypography.arabicUiFontFamily,
                            fontSize: 12,
                            color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.chevron_right,
                    size: 20, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      );
}
