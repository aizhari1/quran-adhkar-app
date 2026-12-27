import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import 'adhkar_screen.dart';

/// «دور باللي انت عايزه»: the adhkar are 140-odd categories, which is fine to
/// browse and useless when you need one now. This finds the dhikr by the name
/// people actually use for it, or by a word inside it.
class AdhkarSearchScreen extends ConsumerStatefulWidget {
  const AdhkarSearchScreen({super.key});

  @override
  ConsumerState<AdhkarSearchScreen> createState() => _AdhkarSearchScreenState();
}

class _AdhkarSearchScreenState extends ConsumerState<AdhkarSearchScreen> {
  final TextEditingController _query = TextEditingController();
  bool _seeded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A reminder or a shared link can arrive with the thing to look for already
    // in the URL, so the screen opens on the answer instead of an empty field.
    if (_seeded) return;
    _seeded = true;
    final q = GoRouterState.of(context).uri.queryParameters['q'];
    if (q != null && q.isNotEmpty) _query.text = q;
  }

  @override

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  /// Arabic is matched without its diacritics and with the letter shapes people
  /// actually type, so «دعاء الهم» finds «دُعَاءُ الْهَمِّ».
  static String norm(String input) {
    var out = input;
    const marks = [
      '\u064B', '\u064C', '\u064D', '\u064E', '\u064F', '\u0650', '\u0651',
      '\u0652', '\u0653', '\u0654', '\u0655', '\u0670', '\u06D6', '\u06D7',
      '\u06D8', '\u06D9', '\u06DA', '\u06DB', '\u06DC', '\u06DF', '\u06E0',
      '\u06E1', '\u06E2', '\u06E3', '\u06E4', '\u06E7', '\u06E8', '\u06EA',
      '\u06EB', '\u06EC', '\u06ED', '\u0640',
    ];
    for (final mark in marks) {
      out = out.replaceAll(mark, '');
    }
    return out
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي')
        .replaceAll('\u0621', '');
  }

  @override
  Widget build(BuildContext context) {
    final sections = ref.watch(adhkarSectionsProvider);
    final q = norm(_query.text.trim());
    return Scaffold(
      appBar: AppBar(title: const Text('دور على ذكر')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
            child: TextField(
              controller: _query,
              autofocus: true,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'دعاء الهم، دعاء السفر، أذكار النوم…',
                prefixIcon: const Center(widthFactor: 1, heightFactor: 1, child: AppIconView(AppIcon.search, size: 20)),
                suffixIcon: _query.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () => setState(_query.clear)),
                isDense: true,
                filled: true,
                fillColor: AppColors.glassFill,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(color: AppColors.glassBorder)),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(color: AppColors.glassBorder)),
              ),
            ),
          ),
          Expanded(
            child: sections.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => const Center(child: Text('تعذر تحميل الأذكار')),
              data: (list) => _results(list, q),
            ),
          ),
        ],
      ),
    );
  }

  Widget _results(List<AdhkarSection> list, String q) {
    if (q.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Text(
            'اكتب اسم الحاجة اللي انت عايزها — «دعاء الهم»، «دعاء السفر»، «أذكار النوم» — وهيظهرلك هو والقسم بتاعه.',
            textAlign: TextAlign.center,
            style: AppTypography.ui(AppTypography.bodySize,
                color: AppColors.textMuted, height: 1.9),
          ),
        ),
      );
    }

    final byTitle = <AdhkarSection>[];
    final byText = <(AdhkarSection, AdhkarItem)>[];
    for (final section in list) {
      if (norm(section.title).contains(q)) byTitle.add(section);
      for (final item in section.items) {
        if (norm(item.textArabic).contains(q)) byText.add((section, item));
      }
    }

    if (byTitle.isEmpty && byText.isEmpty) {
      return Center(
        child: Text('مفيش نتيجة لـ «${_query.text.trim()}»',
            style: AppTypography.ui(AppTypography.bodySize,
                color: AppColors.textMuted)),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
      children: [
        for (final section in byTitle)
          _tile(
            title: section.title,
            subtitle: '${section.items.length} ذكر في القسم',
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => AdhkarSectionPage(section))),
          ),
        for (final (section, item) in byText)
          _tile(
            title: item.textArabic,
            subtitle: section.title,
            arabic: true,
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => AdhkarSectionPage(section))),
          ),
      ],
    );
  }

  Widget _tile({
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool arabic = false,
  }) =>
      Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
            color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.glassBorder)),
        child: ListTile(
          onTap: onTap,
          title: Text(
            title,
            maxLines: arabic ? 3 : 1,
            overflow: TextOverflow.ellipsis,
            textDirection: TextDirection.rtl,
            style: arabic
                ? TextStyle(
                    fontFamily: 'ScheherazadeNew',
                    fontSize: 20,
                    height: 1.7,
                    color: AppColors.textPrimary)
                : AppTypography.ui(AppTypography.bodySize,
                    weight: FontWeight.w600, color: AppColors.textPrimary),
          ),
          subtitle: Text(subtitle,
              style: AppTypography.ui(AppTypography.captionSize,
                  color: AppColors.textMuted)),
          trailing: const Icon(Icons.chevron_left, size: 18),
        ),
      );
}
