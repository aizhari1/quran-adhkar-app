import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../data/qasas_repository.dart';

/// One surah, verse by verse, with al-Muyassar under each verse. Nothing is
/// cut, reordered or summarised: the reader gets the surah as it stands.
class QasasSurahScreen extends ConsumerWidget {
  const QasasSurahScreen({super.key, required this.number});

  final int number;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(qasasProvider);
    return async.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => const Scaffold(body: Center(child: Text('تعذّر التحميل'))),
      data: (collection) {
        final found = collection.surahs.where((s) => s.number == number);
        if (found.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('قصص الأنبياء')),
            body: const Center(child: Text('لا سورة بهذا الرقم')),
          );
        }
        final surah = found.first;
        return Scaffold(
          appBar: AppBar(title: Text('سورة ${surah.name}')),
          body: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            itemCount: surah.verses.length,
            separatorBuilder: (_, __) => Container(
              height: 1,
              margin: const EdgeInsets.symmetric(vertical: 12),
              color: AppColors.glassBorder.withOpacity(0.6),
            ),
            itemBuilder: (context, i) => _VerseBlock(verse: surah.verses[i]),
          ),
        );
      },
    );
  }
}

class _VerseBlock extends StatelessWidget {
  const _VerseBlock({required this.verse});

  final QasasVerse verse;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The number sits on the verse's first line, so a verse that wraps to
          // four lines still has its number beside it and not floating under.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12),
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.mutedGold.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  arabicDigits(verse.ayah),
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.mutedGold),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  verse.text,
                  textAlign: TextAlign.justify,
                  style: TextStyle(
                      fontFamily: AppTypography.quranFontFamily,
                      fontSize: 21,
                      height: 2.0,
                      color: AppColors.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            verse.tafsir,
            textAlign: TextAlign.justify,
            style: TextStyle(
                fontFamily: AppTypography.arabicUiFontFamily,
                fontSize: 13,
                height: 1.9,
                color: AppColors.textSecondary),
          ),
        ],
      );
}
