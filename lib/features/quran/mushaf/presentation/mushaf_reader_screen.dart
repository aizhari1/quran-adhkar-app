import 'dart:async';
import 'dart:convert';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_icons.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../khatma/presentation/khatma_screen.dart';
import 'package:just_audio/just_audio.dart';
import 'package:flutter/rendering.dart';

import '../../presentation/tafsir_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/last_page.dart';
import '../../data/recitation_repository.dart';
import '../../data/surah_metadata.dart';
import 'mushaf_page.dart';


final mushafProvider = FutureProvider<List<dynamic>>((ref) async =>
    jsonDecode(await rootBundle.loadString('assets/quran/quran.json'))
        as List<dynamic>);

String _digits(int n) =>
    n.toString().split('').map((d) => '٠١٢٣٤٥٦٧٨٩'[int.parse(d)]).join();

class MushafReaderScreen extends ConsumerStatefulWidget {
  const MushafReaderScreen({super.key, this.initialPage = 1, this.khatmaId});
  final String? khatmaId;
  final int initialPage;

  @override
  ConsumerState<MushafReaderScreen> createState() => _MushafState();
}

class _MushafState extends ConsumerState<MushafReaderScreen> {
  bool _full = false;
  late int _page = widget.initialPage.clamp(1, 604);
  late final _controller = PageController(initialPage: _page - 1);

  /// The page lays itself out at whatever size fills fifteen lines, so the two
  /// type buttons zoom the whole page instead of changing the type.
  double _zoom = 1;
  AudioPlayer? _player;
  StreamSubscription<PlaybackEvent>? _audioEvents;
  bool _loadingAudio = false;
  bool _playingAudio = false;
  int _audioRequest = 0;
  /// How far the finger travelled on the current page turn.
  double _dragDx = 0;

  void _stopAudio({bool updateUi = true}) {
    _audioRequest++;
    final player = _player;
    final events = _audioEvents;
    _audioEvents = null;
    _player = null;
    if (events != null) unawaited(events.cancel());
    if (player != null) unawaited(player.dispose());
    if (updateUi && mounted && (_loadingAudio || _playingAudio)) {
      setState(() {
        _loadingAudio = false;
        _playingAudio = false;
      });
    }
  }

  Future<void> _toggleAudio(List<dynamic> rows) async {
    if (_loadingAudio || _playingAudio) {
      _stopAudio();
      return;
    }
    final page = _page;
    final request = ++_audioRequest;
    bool current() => mounted && request == _audioRequest;
    setState(() => _loadingAudio = true);
    try {
      final preferences = await SharedPreferences.getInstance();
      final savedReciter = preferences.getInt('reciter_id');
      final reciter = reciters.firstWhere((r) => r.id == savedReciter,
          orElse: () => reciters.first);
      final clips = await RecitationRepository().urlsForPage(
          reciter.id, page, [for (final row in rows) '${row[0]}:${row[1]}']);
      if (!current()) return;
      final player = _player = AudioPlayer();
      await player.setAudioSource(ConcatenatingAudioSource(children: [
        for (final url in clips) AudioSource.uri(url),
      ]));
      if (!current()) return;
      setState(() {
        _loadingAudio = false;
        _playingAudio = true;
      });
      _audioEvents = player.playbackEventStream.listen((event) {
        if (current() && event.processingState == ProcessingState.completed) {
          _stopAudio();
        }
      }, onError: (Object _) {
        if (current()) _audioError();
      });
      // On web play() can return after the first clip, while the queue is
      // still going. Completion comes from the playback state instead.
      await player.play();
    } catch (_) {
      if (current()) _audioError();
    }
  }

  void _audioError() {
    _stopAudio();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content:
            Text('تعذّر تشغيل تلاوة الصفحة. اتأكد من الإنترنت وجرّب تاني.')));
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(lastPageProvider.notifier).save(_page);
    });
  }

  void _pickJuz(List<dynamic> pages) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => GridView.count(
        crossAxisCount: 5,
        padding: const EdgeInsets.all(12),
        children: [
          for (var j = 1; j <= 30; j++)
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _controller.jumpToPage(
                    pages.indexWhere((p) => (p as List).any((a) => a[3] == j)));
              },
              child: Text('جزء ${_digits(j)}'),
            ),
        ],
      ),
    );
  }

  void _pickSurah(List<dynamic> pages) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => ListView.builder(
          itemCount: 114,
          itemBuilder: (_, i) => ListTile(
                title: Text(surahByNumber(i + 1).nameArabic),
                onTap: () {
                  final index = pages.indexWhere((p) =>
                      (p as List).any((a) => a[0] == i + 1 && a[1] == 1));
                  Navigator.pop(ctx);
                  if (index >= 0 && _controller.hasClients)
                    _controller.jumpToPage(index);
                },
              )),
    );
  }

  Future<void> _finishWird(KhatmaPlan plan) async {
    final start = plan.nextStart;
    final end = plan.nextEnd;
    final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: const Text('أتممت الورد؟'),
              content: Text(
                  'سنسجّل الصفحات من ${_digits(start)} إلى ${_digits(end)} في «${plan.name}».'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('رجوع')),
                FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('أتممت الورد')),
              ],
            ));
    if (!mounted || confirm != true) return;
    final saved = ref
        .read(khatmaProvider.notifier)
        .completeWird(plan.id, expectedStart: start);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(saved
            ? 'اتسجّل ورد النهاردة'
            : 'الورد اتغيّر. افتح الختمة وشوف التقدّم.')));
  }

  @override
  void dispose() {
    _stopAudio(updateUi: false);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(mushafProvider);
    final marked = ref.watch(bookmarksProvider).contains(_page);
    final plans = ref.watch(khatmaProvider).plans;
    final plan = plans.where((p) => p.id == widget.khatmaId).firstOrNull;
    final pages = data.valueOrNull;
    final first = pages != null && _page <= pages.length
        ? (pages[_page - 1] as List).first as List
        : null;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: _full
            ? null
            : AppBar(
                leading: BackButton(
                    onPressed: () => context.canPop()
                        ? context.pop()
                        : context.go('/quran')),
                titleSpacing: 8,
                // A row with bounded chips, not a wrapping one: a Wrap let the
                // two pills and the icons beside them run into each other on a
                // narrow screen, and a long surah name is enough to trigger it.
                // The page says the surah and the juz itself, the way the
                // print does, so the bar carries only where he is. Two names
                // for the same thing on one screen is what he called a mess.
                title: FittedBox(
                  fit: BoxFit.scaleDown,
                  // Named, not inherited: in the light theme the bar's own
                  // foreground left the title almost invisible on the cream.
                  child: Text('المصحف · صفحة ${_digits(_page)}',
                      style: TextStyle(color: AppColors.textPrimary)),
                ),
                centerTitle: true,
                actions: [
                  const SizedBox(width: 6),
                  IconButton(
                    icon: _loadingAudio
                        ? const SizedBox.square(
                            dimension: 17,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : AppIconView(
                            _playingAudio ? AppIcon.stop : AppIcon.headphones,
                            size: 22,
                            color: AppColors.textPrimary,
                          ),
                    tooltip: _loadingAudio
                        ? 'إلغاء تحميل التلاوة'
                        : _playingAudio
                            ? 'إيقاف التلاوة'
                            : 'اسمع الصفحة',
                    onPressed: data.hasValue && _page <= data.value!.length
                        ? () => _toggleAudio(
                            data.value![_page - 1] as List<dynamic>)
                        : null,
                  ),
                  PopupMenuButton<double>(
                      tooltip: 'حجم الخط',
                      icon: AppIconView(AppIcon.textSize,
                          size: 22, color: AppColors.textPrimary),
                      onSelected: (zoom) => setState(() => _zoom = zoom),
                      itemBuilder: (_) => const [
                            PopupMenuItem(value: .9, child: Text('صغير')),
                            PopupMenuItem(value: 1.0, child: Text('عادي')),
                            PopupMenuItem(value: 1.1, child: Text('كبير'))
                          ]),
                  IconButton(
                    icon: AppIconView(AppIcon.bookmark,
                        size: 22,
                        filled: marked,
                        color: marked
                            ? AppColors.mutedGold
                            : AppColors.textPrimary),
                    onPressed: () =>
                        ref.read(bookmarksProvider.notifier).toggle(_page),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'خيارات',
                    onSelected: (value) {
                      if (value == 'surah' && pages != null) _pickSurah(pages);
                      if (value == 'juz' && pages != null) _pickJuz(pages);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'surah', child: Text('اذهب إلى سورة')),
                      PopupMenuItem(value: 'juz', child: Text('اذهب إلى جزء')),
                    ],
                  ),
                ],
              ),
        bottomNavigationBar: _full || plan == null
            ? null
            : SafeArea(
                top: false,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  color: AppColors.cardDark,
                  child: Row(children: [
                    Expanded(
                        child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(plan.name,
                              style: TextStyle(
                                  color: AppColors.mutedGold,
                                  fontWeight: FontWeight.w700)),
                          Text(
                              !plan.isActive
                                  ? 'تمّت الختمة'
                                  : plan.wirdDoneToday
                                      ? 'ورد النهاردة مكتمل'
                                      : 'ورد اليوم: ${_digits(plan.nextStart)} إلى ${_digits(plan.nextEnd)}',
                              style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12)),
                        ])),
                    if (plan.isActive && !plan.wirdDoneToday)
                      FilledButton(
                          style: FilledButton.styleFrom(
                              foregroundColor: const Color(0xFF17251E),
                              backgroundColor: const Color(0xFFE4BF71)),
                          onPressed: _page >= plan.nextEnd
                              ? () => _finishWird(plan)
                              : null,
                          child: const Text('أتممت الورد')),
                  ]),
                ),
              ),
        body: data.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => const Center(child: Text('تعذر تحميل المصحف')),
          data: (pages) => ScrollConfiguration(
            behavior: const _MushafScrollBehavior(),
            child: PageView.builder(
              controller: _controller,
              // One path turns a page: the swipe handled below. Leaving the
              // PageView's own drag on as well made a single swipe able to
              // turn two pages, so it is off and the swipe does the work.
              physics: const NeverScrollableScrollPhysics(),
              itemCount: pages.length,
              onPageChanged: (i) {
                _stopAudio();
                setState(() => _page = i + 1);
                ref.read(lastPageProvider.notifier).save(i + 1);
              },
              itemBuilder: (context, i) => LayoutBuilder(
                builder: (context, box) => GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  // A page is turned by swiping it, the way a hand turns paper.
                  onHorizontalDragStart: (_) => _dragDx = 0,
                  onHorizontalDragUpdate: (d) => _dragDx += d.delta.dx,
                  onHorizontalDragEnd: (d) {
                    final velocity = d.primaryVelocity ?? 0;
                    // A quick flick or a deliberate slow drag both turn the
                    // page; only a gesture that is neither is ignored.
                    final travelled = _dragDx.abs() > box.maxWidth * 0.22;
                    if (velocity.abs() < 120 && !travelled) return;
                    final forward = velocity != 0 ? velocity < 0 : _dragDx < 0;
                    // RTL: the next page lies to the left, so a right-to-left
                    // swipe is forward.
                    if (forward) {
                      _turnTo(i + 1, pages.length);
                    } else {
                      _turnTo(i - 1, pages.length);
                    }
                  },
                  // The outer thirds still turn a page on a tap for anyone who
                  // reads that way; the middle toggles the full-screen chrome.
                  onTapUp: (d) {
                    final x = d.localPosition.dx;
                    if (x < box.maxWidth * 0.28) {
                      _turnTo(i + 1, pages.length);
                    } else if (x > box.maxWidth * 0.72) {
                      _turnTo(i - 1, pages.length);
                    } else {
                      setState(() => _full = !_full);
                    }
                  },
                  child:
                      _buildPage(pages[i] as List<dynamic>, _basmalaOf(pages)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The page stays Quran only: the tafsir arrives as a sheet over it and goes
  /// away again, leaving the reader on the same page.
  void _openTafsir(List<dynamic> ayahs, int surah, int ayah) {
    String text = '';
    for (final row in ayahs) {
      if ((row as List)[0] == surah && row[1] == ayah) {
        text = row[2] as String;
        break;
      }
    }
    if (text.isEmpty) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TafsirSheet(
        surah: surah,
        ayah: ayah,
        ayahText: text,
        surahName: surahByNumber(surah).nameArabic,
      ),
    );
  }

  void _turnTo(int index, int total) {
    if (index < 0 || index >= total) return;
    _controller.animateToPage(index,
        duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
  }

  /// The basmala exactly as the dataset writes it (Al-Fatihah 1:1), used to
  /// open every surah except Al-Fatihah and At-Tawbah.
  String _basmalaOf(List<dynamic> pages) {
    final firstPage = pages.first as List<dynamic>;
    final firstAyah = firstPage.first as List<dynamic>;
    return firstAyah[2] as String;
  }

  Widget _buildPage(List<dynamic> ayahs, String basmala) {
    // Paper, in both themes. The print has no night edition, and an inverted
    // page is not the mushaf: ink on cream is, whatever the app is wearing.
    const paper = Color(0xFFFBF7E9);
    const ink = Color(0xFF1B2A20);
    const gold = Color(0xFFB08B45);
    final label = TextStyle(color: gold, fontSize: 13);
    return SafeArea(
      child: Transform.scale(
        scale: _zoom,
        child: Container(
        // No frame: he asked for the page without one, and a page in a box is
        // a card, not a page.
        margin: const EdgeInsets.fromLTRB(8, 6, 8, 8),
        decoration: BoxDecoration(
            color: paper, borderRadius: BorderRadius.circular(10)),
        child: Container(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
              child: Row(
                  // The surah name is the band's job, right below this line.
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text('الجزء ${_digits(ayahs.first[3] as int)}',
                        style: label),
                  ]),
            ),
            Expanded(
              // Fifteen lines, type scaled to the frame, whole words only.
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
                child: MushafPageView(
                  ayahs: ayahs,
                  basmala: basmala,
                  onAyahTap: (surah, ayah) => _openTafsir(ayahs, surah, ayah),
                  // Quran text on paper needs ink, not a tint of the ground.
                  textColor: ink,
                  accent: gold,
                  surahTitleOf: (n) => surahByNumber(n).nameArabic,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 6, top: 2),
              child: Text('﴿ ${_digits(_page)} ﴾', style: label),
            ),
          ]),
        ),
        ),
      ),
    );
  }
}

/// Page turns should answer a mouse drag too, not only a finger, so the
/// mushaf can be read on a laptop.
class _MushafScrollBehavior extends MaterialScrollBehavior {
  const _MushafScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.stylus,
        PointerDeviceKind.invertedStylus,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.unknown,
      };
}

class _ReaderChip extends StatelessWidget {
  const _ReaderChip({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onTap,
        // No pill behind the label: on this bar the fill is the same colour as
        // the bar, so two chips read as two circles running into each other.
        // Plain gold text and a separator do the same job with nothing to
        // collide.
        style: TextButton.styleFrom(
            foregroundColor: AppColors.mutedGold,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            minimumSize: const Size(0, 38),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap),
        child: Text(label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12)),
      );
}
