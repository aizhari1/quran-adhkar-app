import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../data/kids_repository.dart';
import '../../../core/widgets/back_text_button.dart';

/// قصص الأنبياء: the eight stories, each as the Quran tells it.
///
/// The list is the stories and their length, nothing else: no order of merit,
/// no pictures, and no sentence about a prophet that the pages do not carry.
class KidsStoriesScreen extends ConsumerWidget {
  const KidsStoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(kidsStoriesProvider);
    return Scaffold(
      appBar: AppBar(
        leadingWidth: 96,
        leading: const BackTextButton(),
        title: const Text('قصص الأنبياء'),
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Text('تعذّر التحميل',
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  color: AppColors.textSecondary)),
        ),
        data: (stories) => ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          itemCount: stories.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final story = stories[i];
            return _StoryRow(
              title: story.title,
              pages: story.scenes.length,
              onTap: () => context.push('/kids/story/${story.id}'),
            );
          },
        ),
      ),
    );
  }
}

class _StoryRow extends StatelessWidget {
  const _StoryRow({
    required this.title,
    required this.pages,
    required this.onTap,
  });

  final String title;
  final int pages;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            decoration: BoxDecoration(
              color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.glassBorder),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '${arabicDigits(pages)} صفحات',
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 12,
                      color: AppColors.textSecondary),
                ),
                const SizedBox(width: 6),
                Icon(Icons.chevron_right,
                    size: 20, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      );
}
