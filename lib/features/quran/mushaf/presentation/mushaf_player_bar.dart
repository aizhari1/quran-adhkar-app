import 'package:flutter/material.dart';

import '../../../../core/format/arabic_numbers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

/// The recitation of the page, while the user is still reading it.
///
/// It sits at the foot of the Mushaf rather than opening a player screen: the
/// page stays where it is, the words stay under the user's eye, and the bar carries
/// what the user needs to keep going — where the user is, how far in, stop, and the next
/// page without leaving the reader.
class MushafPlayerBar extends StatelessWidget {
  const MushafPlayerBar({
    super.key,
    required this.page,
    required this.surahName,
    required this.loading,
    required this.progress,
    required this.onStop,
    required this.onNextPage,
  });

  final int page;
  final String surahName;

  /// The clips are still being fetched: the bar shows the spinner in place of
  /// the stop mark, so the row never jumps.
  final bool loading;

  /// 0..1 through the page's recitation, or null while it is unknown.
  final double? progress;

  final VoidCallback onStop;
  final VoidCallback onNextPage;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        child: Container(
          padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
          decoration: BoxDecoration(
            color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.glassBorder),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 38,
                height: 38,
                child: loading
                    ? const Center(
                        child: SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(strokeWidth: 2)))
                    : IconButton(
                        tooltip: 'إيقاف التلاوة',
                        padding: EdgeInsets.zero,
                        icon: const Icon(Icons.stop_rounded, size: 22),
                        color: AppColors.deepEmerald,
                        onPressed: onStop,
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'تلاوة الصفحة · $surahName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontFamily: AppTypography.arabicUiFontFamily,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 4,
                        backgroundColor: AppColors.glassBorder,
                        valueColor: AlwaysStoppedAnimation<Color>(
                            AppColors.mutedGold),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text('صفحة ${arabicDigits(page)}',
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 11.5,
                      color: AppColors.textSecondary)),
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'الصفحة اللي بعدها',
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.skip_next_rounded, size: 22),
                color: AppColors.textSecondary,
                onPressed: onNextPage,
              ),
            ],
          ),
        ),
      );
}
