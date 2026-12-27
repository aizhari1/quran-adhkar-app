import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/format/arabic_numbers.dart';
import '../../../core/format/arabic_search.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../data/surah_metadata.dart';

/// Search the whole mushaf by a word. The text is the app's own copy, so a
/// result is always the ayah that is actually on the page.
class QuranSearchScreen extends StatefulWidget {
  const QuranSearchScreen({super.key});

  @override
  State<QuranSearchScreen> createState() => _QuranSearchScreenState();
}

class _QuranSearchScreenState extends State<QuranSearchScreen> {
  final TextEditingController _query = TextEditingController();
  List<_Hit>? _all;
  List<_Hit> _hits = const [];
  List<SurahMeta> _surahHits = const [];
  int? _pageHit;
  bool _loading = true;

  bool _seeded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_seeded) return;
    _seeded = true;
    final q = GoRouterState.of(context).uri.queryParameters['q'];
    if (q != null && q.isNotEmpty) {
      _query.text = q;
      if (_all != null) _search(q);
      else _pending = q;
    }
  }

  String? _pending;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final pages =
        jsonDecode(await rootBundle.loadString('assets/quran/quran.json'))
            as List<dynamic>;
    final all = <_Hit>[];
    for (var p = 0; p < pages.length; p++) {
      for (final row in pages[p] as List<dynamic>) {
        final r = row as List<dynamic>;
        all.add(_Hit(
          surah: r[0] as int,
          ayah: r[1] as int,
          text: r[2] as String,
          page: p + 1,
          plain: _norm(r[2] as String),
        ));
      }
    }
    if (!mounted) return;
    setState(() {
      _all = all;
      _loading = false;
    });
    final pending = _pending;
    if (pending != null) _search(pending);
    if (_pending != null) _search(_pending!);
  }

  /// The same normalisation the hadith search uses, so a query written one way
  /// finds both the verse and the narration.
  static String _norm(String input) => plainArabic(input);

  void _search(String raw) {
    final q = _norm(raw.trim());
    final all = _all;
    if (all == null) return;
    if (q.isEmpty) {
      setState(() {
        _hits = const [];
        _surahHits = const [];
        _pageHit = null;
      });
      return;
    }

    // A number in the field is a page, the way the page box in the reader takes
    // one: «١٢» or «12» both land on page twelve.
    final digits = arabicToLatinDigits(raw.trim());
    final asPage = int.tryParse(digits);
    final pageHit = (asPage != null && asPage >= 1 && asPage <= 604)
        ? asPage
        : null;

    // The surah list answers to its own names: «الكهف» finds the surah even when
    // the word itself is not in a verse on that page.
    final surahHits = <SurahMeta>[];
    for (final surah in allSurahs) {
      final names = [
        _norm(surah.nameArabic),
        _norm(surah.nameTransliteration),
        _norm(surah.nameEnglish),
      ];
      if (names.any((n) => n.isNotEmpty && n.contains(q))) surahHits.add(surah);
      if (surahHits.length >= 12) break;
    }

    final hits = <_Hit>[];
    for (final hit in all) {
      if (hit.plain.contains(q)) {
        hits.add(hit);
        if (hits.length >= 300) break;
      }
    }
    setState(() {
      _hits = hits;
      _surahHits = surahHits;
      _pageHit = pageHit;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('دور في القرآن')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
            child: TextField(
              controller: _query,
              autofocus: true,
              onChanged: _search,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'كلمة من آية، أو اسم سورة، أو رقم صفحة',
                prefixIcon: const Center(widthFactor: 1, heightFactor: 1, child: AppIconView(AppIcon.search, size: 20)),
                suffixIcon: _query.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _query.clear();
                          _search('');
                        }),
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
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_query.text.trim().isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Text(
            'اكتب كلمة ولو من غير تشكيل، وهيطلعلك كل آية فيها الكلمة، واسم السورة ورقم الآية معاها.\n\nوينفع تكتب اسم سورة، أو رقم صفحة من ١ لـ٦٠٤، وتفتحها على طول في المصحف.',
            textAlign: TextAlign.center,
            style: AppTypography.ui(AppTypography.bodySize,
                color: AppColors.textMuted, height: 1.9),
          ),
        ),
      );
    }
    if (_hits.isEmpty && _surahHits.isEmpty && _pageHit == null) {
      return Center(
        child: Text('مفيش حاجة بـ«${_query.text.trim()}»',
            style: AppTypography.ui(AppTypography.bodySize,
                color: AppColors.textMuted)),
      );
    }
    final leading = <Widget>[
      if (_pageHit != null)
        _Tile(
          title: 'افتح صفحة ${arabicDigits(_pageHit!)}',
          subtitle: 'الصفحة المطبوعة',
          onTap: () => context.push('/mushaf?page=$_pageHit'),
        ),
      for (final surah in _surahHits)
        _Tile(
          title: surah.nameArabic,
          subtitle:
              'سورة ${arabicDigits(surah.number)} · تبدأ صفحة ${arabicDigits(surah.pageStart)}',
          onTap: () => context.push('/mushaf?page=${surah.pageStart}'),
        ),
      if (_hits.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text('آيات فيها «${_query.text.trim()}»',
                style: AppTypography.ui(AppTypography.captionSize,
                    color: AppColors.textMuted)),
          ),
        ),
    ];
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
      itemCount: leading.length + _hits.length,
      itemBuilder: (context, i) {
        if (i < leading.length) return leading[i];
        final hit = _hits[i - leading.length];
        final name = surahByNumber(hit.surah).nameArabic;
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
              color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.glassBorder)),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            // A result opens where the ayah can be tapped: the text reader, on that
            // page. The printed page is the reading view, not a place to land on
            // an ayah from a search.
            onTap: () => context.push('/mushaf?page=${hit.page}'),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(hit.text,
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(
                          fontFamily: 'ScheherazadeNew',
                          fontSize: 21,
                          height: 1.9,
                          color: Color(0xFFEFEBE0))),
                  const SizedBox(height: 6),
                  Text('$name · ${arabicDigits(hit.ayah)}',
                      style: AppTypography.ui(AppTypography.captionSize,
                          color: AppColors.mutedGold)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// One line in the results: a page, or a surah, with what it opens.
class _Tile extends StatelessWidget {
  const _Tile({required this.title, required this.subtitle, required this.onTap});

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
            color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.glassBorder)),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              Icon(Icons.menu_book_outlined,
                  size: 18, color: AppColors.mutedGold),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: AppTypography.ui(AppTypography.bodySize,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: AppTypography.ui(AppTypography.captionSize,
                            color: AppColors.textMuted)),
                  ],
                ),
              ),
            ]),
          ),
        ),
      );
}

class _Hit {
  const _Hit({
    required this.surah,
    required this.ayah,
    required this.text,
    required this.page,
    required this.plain,
  });

  final int surah;
  final int ayah;
  final String text;
  final int page;
  final String plain;
}
