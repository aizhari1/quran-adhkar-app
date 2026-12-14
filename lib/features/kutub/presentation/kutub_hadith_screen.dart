import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../data/kutub_repository.dart';

/// One narration, whole.
///
/// The body is the source's text end to end, isnad included, at a size and
/// leading chosen for reading rather than for fitting. السابق and التالي step
/// through the same book in its own order, so a reader who came from a search
/// result stays in the book they landed in.
class KutubHadithScreen extends ConsumerWidget {
  const KutubHadithScreen({
    super.key,
    required this.book,
    this.index,
    this.number,
  });

  final String book;

  /// The narration's position in its book, when the reader came from the book's
  /// list or a search result.
  final int? index;

  /// The collection's own number, when the reader came from a citation (the
  /// children's corner cites by number, not by position).
  final String? number;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(kutubBookProvider(book));
    return async.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => const Scaffold(body: Center(child: Text('تعذّر التحميل'))),
      data: (data) {
        var at = index;
        if (at == null && number != null) {
          final found = data.narrations.indexWhere((n) => n.number == number);
          at = found < 0 ? null : found;
        }
        if (at == null || at < 0 || at >= data.narrations.length) {
          return Scaffold(
            appBar: AppBar(title: Text(data.info.nameAr)),
            body: const Center(child: Text('لا نص في هذا الموضع')),
          );
        }
        final position = at;
        final narration = data.narrations[position];
        return Scaffold(
          appBar: AppBar(
            title: Text(
              data.info.nameAr,
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily, fontSize: 16),
            ),
            actions: [
              IconButton(
                tooltip: 'مشاركة',
                icon: const Icon(Icons.ios_share, size: 20),
                onPressed: () => SharePlus.instance.share(ShareParams(
                  text: '${narration.text}\n\n'
                      '— ${data.info.nameAr}، ${arabicDigits(narration.number)}. '
                      'النص كما ورد في مصدره.',
                )),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${data.info.authorAr} · الحديث '
                  '${arabicDigits(narration.number)} من '
                  '${arabicThousands(data.narrations.length)}',
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 11.5,
                      color: AppColors.mutedGold),
                ),
                const SizedBox(height: 16),
                Text(
                  narration.text,
                  textAlign: TextAlign.justify,
                  style: TextStyle(
                      fontFamily: AppTypography.quranFontFamily,
                      fontSize: 22,
                      height: 2.0,
                      color: AppColors.textPrimary),
                ),
                const SizedBox(height: 24),
                Container(height: 1, color: AppColors.glassBorder),
                const SizedBox(height: 12),
                Text(
                  '${data.info.nameAr} — النسخة العربية. النص كاملًا كما ورد '
                  'في مصدره، بإسناده، بلا تصرف، وبترقيم المصدر نفسه.',
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 12,
                      height: 1.7,
                      color: AppColors.textSecondary),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    if (position > 0)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => context
                              .pushReplacement('/kutub/$book/${position - 1}'),
                          icon: const Icon(Icons.chevron_left, size: 18),
                          label: const Text('السابق'),
                        ),
                      ),
                    if (position > 0 && position < data.narrations.length - 1)
                      const SizedBox(width: 10),
                    if (position < data.narrations.length - 1)
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => context
                              .pushReplacement('/kutub/$book/${position + 1}'),
                          icon: const Icon(Icons.chevron_right, size: 18),
                          label: const Text('التالي'),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
