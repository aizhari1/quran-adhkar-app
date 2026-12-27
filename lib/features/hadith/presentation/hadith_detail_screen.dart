import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../data/hadith_repository.dart';

/// One hadith, read in full.
///
/// The body is the source's text end to end, takhrij included, at a size and
/// leading chosen for reading rather than for fitting. The source block under
/// the rule says where the text came from and that the app did not touch it,
/// because a hadith screen that hides its provenance is asking to be trusted on
/// the app's word alone.
class HadithDetailScreen extends ConsumerWidget {
  const HadithDetailScreen({super.key, required this.number});

  final int number;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(hadithCollectionProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text('الحديث ${arabicDigits(number)}'),
        actions: [
          IconButton(
            tooltip: 'مشاركة',
            icon: const AppIconView(AppIcon.share, size: 20),
            onPressed: () {
              final collection = async.valueOrNull;
              final entry = collection?.byNumber(number);
              if (collection == null || entry == null) return;
              SharePlus.instance.share(ShareParams(
                text: 'الحديث ${arabicDigits(entry.number)} من '
                    '${collection.name}\n\n${entry.text}\n\n'
                    '— ${collection.name}، النص كما ورد في مصدره.',
              ));
            },
          ),
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => const Center(child: Text('تعذّر تحميل الحديث')),
        data: (collection) {
          final entry = collection.byNumber(number);
          if (entry == null) {
            return Center(
              child: Text('لا يوجد حديث بهذا الرقم',
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      color: AppColors.textSecondary)),
            );
          }
          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 26),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        entry.text,
                        textAlign: TextAlign.justify,
                        style: TextStyle(
                            fontFamily: AppTypography.classicArabic,
                            fontSize: 21,
                            height: 2.05,
                            color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 26),
                      Container(height: 1, color: AppColors.glassBorder),
                      const SizedBox(height: 14),
                      Text('المصدر',
                          style: TextStyle(
                              fontFamily: AppTypography.arabicUiFontFamily,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.mutedGold)),
                      const SizedBox(height: 6),
                      Text(
                        '${collection.name} — النسخة العربية '
                        '(${collection.edition}). النص كما ورد في مصدره بلا '
                        'تصرف، والتخريج جزء من نص الحديث في هذا المصدر.',
                        style: TextStyle(
                            fontFamily: AppTypography.arabicUiFontFamily,
                            fontSize: 12,
                            height: 1.7,
                            color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        collection.sourceUrl,
                        style: TextStyle(
                            fontFamily: AppTypography.arabicUiFontFamily,
                            fontSize: 12,
                            color: AppColors.textSecondary.withOpacity(0.8)),
                      ),
                    ],
                  ),
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: _StepButton(
                          label: 'السابق',
                          icon: Icons.chevron_left,
                          onPressed: collection.byNumber(number - 1) == null
                              ? null
                              : () => context.pushReplacement(
                                  '/hadith/${number - 1}'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StepButton(
                          label: 'التالي',
                          icon: Icons.chevron_right,
                          trailingIcon: true,
                          onPressed: collection.byNumber(number + 1) == null
                              ? null
                              : () => context.pushReplacement(
                                  '/hadith/${number + 1}'),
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

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.trailingIcon = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool trailingIcon;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final colour =
        enabled ? AppColors.textPrimary : AppColors.textSecondary.withOpacity(0.4);
    final children = [
      Icon(icon, size: 18, color: colour),
      const SizedBox(width: 6),
      Text(label,
          style: TextStyle(
              fontFamily: AppTypography.arabicUiFontFamily,
              fontSize: 13,
              color: colour)),
    ];
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 12),
        side: BorderSide(color: AppColors.glassBorder),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: trailingIcon ? children.reversed.toList() : children,
      ),
    );
  }
}
