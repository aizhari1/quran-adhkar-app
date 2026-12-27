/// «سمّع لنفسك»: the ayah he is on is printed on the page, the ayat after it
/// stay covered until he uncovers them, and he marks the ones he got wrong.
///
/// No model and no microphone: nothing here can tell him a right recitation was
/// wrong. The automatic listener stays one press away, marked experimental.
library;

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../quran/data/surah_metadata.dart';
import 'mushaf_recite_page.dart';
import 'recitation_screen.dart';

/// The printed page each ayah of a surah is on, in ayah order.
final _ayahPagesProvider =
    FutureProvider.family<List<int>, int>((ref, surah) async {
  final pages =
      jsonDecode(await rootBundle.loadString('assets/quran/quran.json'))
          as List<dynamic>;
  // The file is the mushaf page by page, so a row's page is its place in the
  // outer list. (The fourth field of a row is the juz, not the page.)
  return [
    for (var page = 0; page < pages.length; page++)
      for (final row in pages[page] as List<dynamic>)
        if ((row[0] as num).toInt() == surah) page + 1,
  ];
});

class SelfReciteScreen extends ConsumerStatefulWidget {
  const SelfReciteScreen({
    super.key,
    this.surah = 1,
    this.surahName,
    this.initiallyStarted = false,
    this.initiallyShown = 0,
  });

  final int surah;
  final String? surahName;

  /// For a still: the screen as it looks once he has started and uncovered
  /// [initiallyShown] ayat. A still cannot press a button and wait for a page
  /// to load, and the frame that matters is the one with the ayah on it.
  final bool initiallyStarted;
  final int initiallyShown;

  @override
  ConsumerState<SelfReciteScreen> createState() => _SelfReciteScreenState();
}

class _SelfReciteScreenState extends ConsumerState<SelfReciteScreen> {
  late bool _started = widget.initiallyStarted;

  /// How many ayahs are uncovered, from the first.
  late int _shown = widget.initiallyShown;
  final Set<int> _wrong = <int>{};

  /// The ayah numbers marked in an earlier sitting with this surah.
  List<String> _before = const [];

  String get _key => 'recite_mistakes_${widget.surah}';

  @override
  void initState() {
    super.initState();
    _loadBefore();
  }

  Future<void> _loadBefore() async {
    final p = await SharedPreferences.getInstance();
    if (mounted) setState(() => _before = p.getStringList(_key) ?? const []);
  }

  @override
  void didUpdateWidget(SelfReciteScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.surah != widget.surah) {
      _restart();
      _loadBefore();
    }
  }

  void _restart() => setState(() {
        _started = false;
        _shown = 0;
        _wrong.clear();
      });

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    final list = (_wrong.toList()..sort()).map((i) => '${i + 1}').toList();
    await p.setStringList(_key, list);
  }

  void _toggleWrong() {
    final at = _shown - 1;
    setState(() => _wrong.contains(at) ? _wrong.remove(at) : _wrong.add(at));
    _save();
  }

  void _reveal(int total) {
    if (_shown >= total) return;
    setState(() {
      _started = true;
      _shown++;
    });
    // A finished surah with nothing marked clears the older list.
    if (_shown == total) _save();
  }

  String _numbers(Iterable<String> ayahs) =>
      ayahs.map((n) => arabicDigits(int.parse(n))).join('، ');

  @override
  Widget build(BuildContext context) {
    final ayahsAsync = ref.watch(surahAyahsProvider(widget.surah));
    final pagesAsync = ref.watch(_ayahPagesProvider(widget.surah));
    final ayahs = ayahsAsync.valueOrNull;
    final pages = pagesAsync.valueOrNull;
    final ready = ayahs != null &&
        ayahs.isNotEmpty &&
        pages != null &&
        pages.length == ayahs.length;
    // A page that never arrives is not a page. The screen used to sit on a
    // spinner forever when the mushaf asset could not be read, which looks
    // exactly like a button that does nothing.
    final failed = ayahsAsync.hasError || pagesAsync.hasError;
    // Stripped from release builds. The still needs to say why the page is not
    // there, not only that it is not there.
    assert(() {
      // ignore: avoid_print
      print('SELF_RECITE ready=$ready ayahs=${ayahs?.length} pages=${pages?.length} '
          'ayahsLoading=${ayahsAsync.isLoading} pagesLoading=${pagesAsync.isLoading} '
          'ayahsErr=${ayahsAsync.error} pagesErr=${pagesAsync.error} '
          'started=$_started shown=$_shown');
      return true;
    }());

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.surahName ?? surahByNumber(widget.surah).nameArabic),
        actions: [
          IconButton(
            tooltip: 'المستمع الآلي (تجريبي)',
            icon: const Icon(Icons.mic_none),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => RecitationScreen(
                    surah: widget.surah, surahName: widget.surahName))),
          ),
        ],
      ),
      body: ready
          ? SafeArea(child: _body(ayahs, pages))
          : Center(
              child: failed
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('مش قادر أقرأ صفحات المصحف',
                            style: TextStyle(
                                fontSize: 14, color: AppColors.textSecondary)),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          onPressed: () {
                            ref.invalidate(surahAyahsProvider(widget.surah));
                            ref.invalidate(_ayahPagesProvider(widget.surah));
                          },
                          child: const Text('جرّب تاني'),
                        ),
                      ],
                    )
                  : const CircularProgressIndicator(),
            ),
    );
  }

  Widget _body(List<String> ayahs, List<int> pages) {
    final total = ayahs.length;
    final last = _shown - 1;
    final done = _shown == total;
    return Column(
      children: [
        Expanded(
          child: MushafRecitePage(
            // The page follows the ayah, so a long surah turns its own pages.
            page: pages[last < 0 ? 0 : last],
            surah: widget.surah,
            ayahs: ayahs,
            revealed: {for (var i = 0; i < _shown; i++) i},
            cover: true,
            started: _started,
            // Pressing start shows the ayah he is about to recite. A covered
            // page with nothing on it is not a screen to recite from, and that
            // is what the first build of this screen did.
            onStart: () => setState(() {
              _started = true;
              if (_shown == 0) _shown = 1;
            }),
          ),
        ),
        if (_started) ...[
          // The ayah itself, because a printed line that two ayahs share only
          // shows once both are uncovered.
          if (last >= 0)
            Container(
              constraints: const BoxConstraints(maxHeight: 132),
              margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              width: double.infinity,
              decoration: BoxDecoration(
                color: _wrong.contains(last)
                    ? const Color(0x1FB3261E)
                    : AppColors.deepEmerald.withOpacity(0.07),
                borderRadius: BorderRadius.circular(18),
              ),
              child: SingleChildScrollView(
                child: Text('${ayahs[last]} ﴿${arabicDigits(_shown)}﴾',
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                        fontFamily: 'UthmanicHafs',
                        fontSize: 22,
                        height: 1.9,
                        color: AppColors.textPrimary)),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              done
                  ? (_wrong.isEmpty
                      ? 'ختمت السورة من غير ولا علامة'
                      : 'راجع الآيات: ${_numbers((_wrong.toList()..sort()).map((i) => '${i + 1}'))}')
                  : 'سمّع الآية ${arabicDigits(_shown + 1)} من ${arabicDigits(total)}، وبعدها اكشفها',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Row(children: [
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: done ? _restart : () => _reveal(total),
                  child: Text(done ? 'من الأول' : 'اكشف الآية'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: last < 0 ? null : _toggleWrong,
                  child: Text(_wrong.contains(last) ? 'شيل العلامة' : 'غلطت'),
                ),
              ),
            ]),
          ),
        ] else if (_before.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
            child: Text('آخر مرة علّمت على الآيات: ${_numbers(_before)}',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          ),
      ],
    );
  }
}
