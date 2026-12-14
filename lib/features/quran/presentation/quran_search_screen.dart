import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format/arabic_numbers.dart';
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

  /// Diacritics and the letter shapes people leave out when typing are dropped
  /// before comparing, so «الرحمن» finds «ٱلرَّحۡمَٰنِ».
  static String _norm(String input) {
    var out = input;
    const marks = [
      '\u064B', '\u064C', '\u064D', '\u064E', '\u064F', '\u0650', '\u0651',
      '\u0652', '\u0653', '\u0654', '\u0655', '\u0656', '\u0657', '\u0658',
      '\u0670', '\u06D6', '\u06D7', '\u06D8', '\u06D9', '\u06DA', '\u06DB',
      '\u06DC', '\u06DF', '\u06E0', '\u06E1', '\u06E2', '\u06E3', '\u06E4',
      '\u06E7', '\u06E8', '\u06EA', '\u06EB', '\u06EC', '\u06ED', '\u0640',
    ];
    for (final mark in marks) {
      out = out.replaceAll(mark, '');
    }
    return out
        .replaceAll('ٱ', 'ا')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي')
        .replaceAll('\u0621', '');
  }

  void _search(String raw) {
    final q = _norm(raw.trim());
    final all = _all;
    if (all == null) return;
    if (q.isEmpty) {
      setState(() => _hits = const []);
      return;
    }
    final hits = <_Hit>[];
    for (final hit in all) {
      if (hit.plain.contains(q)) {
        hits.add(hit);
        if (hits.length >= 300) break;
      }
    }
    setState(() => _hits = hits);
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
                hintText: 'اكتب كلمة من الآية',
                prefixIcon: const Icon(Icons.search, size: 20),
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
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: AppColors.glassBorder)),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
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
            'اكتب كلمة ولو من غير تشكيل، وهيطلعلك كل آية فيها الكلمة، واسم السورة ورقم الآية معاها.',
            textAlign: TextAlign.center,
            style: AppTypography.ui(AppTypography.bodySize,
                color: AppColors.textMuted, height: 1.9),
          ),
        ),
      );
    }
    if (_hits.isEmpty) {
      return Center(
        child: Text('مفيش آية فيها «${_query.text.trim()}»',
            style: AppTypography.ui(AppTypography.bodySize,
                color: AppColors.textMuted)),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
      itemCount: _hits.length,
      itemBuilder: (context, i) {
        final hit = _hits[i];
        final name = surahByNumber(hit.surah).nameArabic;
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
              color: AppColors.glassFill,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.glassBorder)),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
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
