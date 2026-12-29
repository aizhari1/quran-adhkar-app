import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';
import 'mushaf_player_bar.dart';
import '../../data/surah_metadata.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/format/arabic_numbers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/back_text_button.dart';
import '../../data/last_page.dart';
import '../data/ayah_map.dart';
import '../data/ayah_x.dart';
import '../data/plate_crops.dart';
import 'ayah_actions_sheet.dart';
import '../../data/recitation_repository.dart';
import '../../khatma/presentation/khatma_screen.dart';
import '../../data/quran_pages.dart';

/// The printed Madinah page, as printed: 604 pages of the KFGQPC Madinah mushaf
/// rendered by Sakina (light set, 1080×2160), shown one page at a time inside a
/// frame the app draws itself.
///
/// Page images rather than a per-page font: the font route needs a newer Flutter
/// than this project pins, and the images are the plate itself rather than
/// something imitating it. The cost is the APK size, and it is in the report.
///
/// This is the reader the app opens at /mushaf, and the only mushaf in the app:
/// the text reader is gone, and everything that used to open it (search results,
/// bookmarks, the surah list, the khatma bar) opens the printed page instead.
class MushafPagesScreen extends ConsumerStatefulWidget {
  const MushafPagesScreen({super.key, this.initialPage = 1, this.khatmaId});

  final int initialPage;
  final String? khatmaId;

  @override
  ConsumerState<MushafPagesScreen> createState() => _MushafPagesScreenState();
}

class _MushafPagesScreenState extends ConsumerState<MushafPagesScreen>
    with SingleTickerProviderStateMixin {
  static const int pageCount = 604;

  /// The reading bar: 1 is the bar in place, 0 is the page taking its space.
  /// A vertical drag up hides it, a vertical drag down brings it back — the
  /// gestures the page can spare, because a tap on the text opens the tafsir
  /// and a horizontal drag turns the page.
  late final AnimationController _bar = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
    value: 1,
  );

  bool get _immersive => _bar.value < 0.5;

  void _setBar({required bool visible}) {
    if (visible) {
      _bar.forward();
    } else {
      _bar.reverse();
    }
  }

  late final PageController _controller =
      PageController(initialPage: widget.initialPage.clamp(1, pageCount) - 1);
  late int _page = widget.initialPage.clamp(1, pageCount);

  AudioPlayer? _player;
  StreamSubscription<PlaybackEvent>? _audioEvents;
  bool _loadingAudio = false;
  bool _playingAudio = false;
  int _audioRequest = 0;

  /// The ayahs of the page being recited, in the order the clips play, so the
  /// player's current clip can be turned back into the ayah under it.
  List<AyahRef> _pageAyahs = const [];
  StreamSubscription<int?>? _indexSub;

  /// The ayah the recitation is on, and the ayah a tap just landed on. One of
  /// them, never both, is what the page draws a band over.
  AyahRef? _playingAyah;
  AyahRef? _tappedAyah;

  @override
  void initState() {
    super.initState();
    // The bar's height is read in build, so each frame of the animation has to
    // rebuild the Scaffold for the page to actually take the space.
    _bar.addListener(() {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(lastPageProvider.notifier).save(_page);
    });
  }

  @override
  void dispose() {
    _stopAudio(updateUi: false);
    _bar.dispose();
    _controller.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- audio ---
  // The page is recited from the same source the text reader used: the ayah
  // clips of the chosen reciter for this page, played in order.

  void _stopAudio({bool updateUi = true}) {
    _audioRequest++;
    final player = _player;
    final events = _audioEvents;
    _audioEvents = null;
    _player = null;
    final indexSub = _indexSub;
    _indexSub = null;
    if (events != null) unawaited(events.cancel());
    if (indexSub != null) unawaited(indexSub.cancel());
    if (player != null) unawaited(player.dispose());
    if (updateUi && mounted && (_loadingAudio || _playingAudio)) {
      setState(() {
        _loadingAudio = false;
        _playingAudio = false;
        _playingAyah = null;
      });
    }
  }

  Future<void> _toggleAudio() async {
    if (_loadingAudio || _playingAudio) {
      _stopAudio();
      return;
    }
    final page = _page;
    final request = ++_audioRequest;
    bool current() => mounted && request == _audioRequest;
    setState(() => _loadingAudio = true);
    try {
      final pages = await ref.read(mushafProvider.future);
      if (!current()) return;
      if (page < 1 || page > pages.length) {
        _audioError();
        return;
      }
      final rows = pages[page - 1] as List<dynamic>;
      final preferences = await SharedPreferences.getInstance();
      final savedReciter = preferences.getInt('reciter_id');
      final reciter = reciters.firstWhere((r) => r.id == savedReciter,
          orElse: () => reciters.first);
      final clips = await RecitationRepository().urlsForPage(
          reciter.id, page, [for (final row in rows) '${row[0]}:${row[1]}']);
      if (!current()) return;
      final player = _player = AudioPlayer();
      _pageAyahs = [
        for (final row in rows)
          AyahRef(
              surah: (row[0] as num).toInt(), ayah: (row[1] as num).toInt()),
      ];
      await player.setAudioSource(ConcatenatingAudioSource(children: [
        for (final url in clips) AudioSource.uri(url),
      ]));
      if (!current()) return;
      // The clip that is playing names the ayah: the page's clips were built in
      // the page's ayah order, so the index is the position in _pageAyahs.
      _indexSub = player.currentIndexStream.listen((index) {
        if (!current() || index == null) return;
        if (index < 0 || index >= _pageAyahs.length) return;
        setState(() => _playingAyah = _pageAyahs[index]);
      });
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

  // --------------------------------------------------------------- khatma ---

  Future<void> _finishWird(KhatmaPlan plan) async {
    final start = plan.nextStart;
    final end = plan.nextEnd;
    final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: const Text('أتممت الورد؟'),
              content: Text(
                  'سنسجّل الصفحات من ${arabicDigits(start)} إلى ${arabicDigits(end)} في «${plan.name}».'),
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

  // ---------------------------------------------------------------- jumps ---

  void _jumpTo(int page) {
    final target = page.clamp(1, pageCount);
    _stopAudio();
    _controller.jumpToPage(target - 1);
    setState(() => _page = target);
    ref.read(lastPageProvider.notifier).save(target);
  }

  Widget _barWidget(bool marked, String surahName) => AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.textPrimary,
        iconTheme: IconThemeData(color: AppColors.textPrimary),
        actionsIconTheme: IconThemeData(color: AppColors.textPrimary),
        systemOverlayStyle: AppColors.isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        shape: const RoundedRectangleBorder(),
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: const BackTextButton(),
        leadingWidth: 96,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
              surahName.isEmpty
                  ? 'المصحف · صفحة ${arabicDigits(_page)}'
                  : '$surahName · صفحة ${arabicDigits(_page)}',
              style: TextStyle(
                  fontFamily: AppTypography.classicArabic,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: AppIconView(AppIcon.search,
                size: 22, color: AppColors.textPrimary),
            tooltip: 'دور في المصحف',
            onPressed: () => context.push('/quransearch'),
          ),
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
            onPressed: _toggleAudio,
          ),
          IconButton(
            icon: AppIconView(AppIcon.bookmark,
                size: 22,
                filled: marked,
                color: marked ? AppColors.mutedGold : AppColors.textPrimary),
            tooltip: marked ? 'شيل العلامة' : 'علّم الصفحة',
            onPressed: () => ref.read(bookmarksProvider.notifier).toggle(_page),
          ),
          PopupMenuButton<String>(
            tooltip: 'خيارات',
            icon: AppIconView(AppIcon.more,
                size: 22, color: AppColors.textPrimary),
            onSelected: (value) {
              if (value == 'jump') _pickPage();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'jump', child: Text('اذهب إلى صفحة')),
            ],
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final marked = ref.watch(bookmarksProvider).contains(_page);
    final plans = ref.watch(khatmaProvider).plans;
    final plan = plans.where((p) => p.id == widget.khatmaId).firstOrNull;
    final barHeight = kToolbarHeight + MediaQuery.of(context).padding.top;
    final surahName = _pageSurahName();

    // The reading surface is cream, so the status bar icons must be dark: the
    // app-wide style is light for the green heads, and on this page that left
    // a white clock and battery on cream.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppColors.isDark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
      backgroundColor: AppColors.cream,
      // The bar stays: it carries the surah, the page and the way back.
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(barHeight),
        child: _barWidget(marked, surahName),
      ),
      bottomNavigationBar: plan == null ? null : _khatmaBar(plan),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          children: [
            Expanded(
              // The page is a sheet of paper, not a card on the cream ground:
              // the printed page's own white margin runs edge to edge, and the
              // cream stays on the bar above it.
              child: GestureDetector(
                // The one gesture the page can spare: a tap on the text opens
                // the tafsir and a horizontal drag turns the page, so the bar
                // answers to a vertical drag and nothing else.
                behavior: HitTestBehavior.translucent,
                onVerticalDragEnd: (details) {
                  // The bar used to collapse to nothing on an upward drag, and
                  // the reading screen was then a page with no title and no way
                  // back. It keeps its place now: the drag does nothing.
                },
                child: ColoredBox(
                // The plate is a sheet of paper, so the room around it is the
                // paper too: white bands made the page look cut out of the app.
                color: const Color(0xFFF7F2E4),
                child: PageView.builder(
          controller: _controller,
          // An Arabic page turns to the right: the reader drags the sheet from
          // the left towards the right and the next page comes with it. The
          // still test asserts this on every run. This is the printed reader
          // only; the rest of the app's navigation is untouched.
          reverse: false,
          itemCount: pageCount,
          onPageChanged: (i) {
            _stopAudio();
            setState(() {
              _page = i + 1;
              _tappedAyah = null;
            });
            ref.read(lastPageProvider.notifier).save(i + 1);
          },
                itemBuilder: (context, i) => MushafPageSheet(
                  page: i + 1,
                  highlight: i + 1 == _page ? (_tappedAyah ?? _playingAyah) : null,
                  onHighlight: (ref) {
                    if (mounted) setState(() => _tappedAyah = ref);
                  },
                ),
              ),
              ),
              ),
            ),
            if (_loadingAudio || _playingAudio) _audioBar(),
          ],
        ),
      ),
      ),
    );
  }

  /// The recitation bar: shown while the page is loading or playing, so the
  /// player lives on the page the user is reading instead of on a screen of its own.
  Widget _audioBar() {
    final player = _player;
    return StreamBuilder<Duration>(
      stream: player?.positionStream,
      builder: (context, snapshot) {
        final total = player?.duration;
        final at = snapshot.data;
        final progress = (total != null && at != null && total.inMilliseconds > 0)
            ? (at.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0)
            : null;
        return MushafPlayerBar(
          page: _page,
          surahName: _pageSurahName(),
          loading: _loadingAudio,
          progress: progress,
          onStop: _stopAudio,
          onNextPage: () {
            if (_page < pageCount) {
              _controller.nextPage(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic);
            }
          },
        );
      },
    );
  }

  /// The surah the page opens on, for the bar's label.
  String _pageSurahName() {
    // Watched, not read: the mushaf is read from disk on the first frame, and a
    // read here left the bar without the surah name until something else
    // happened to rebuild it.
    final pages = ref.watch(mushafProvider).valueOrNull;
    if (pages == null || _page < 1 || _page > pages.length) return '';
    try {
      final rows = pages[_page - 1] as List<dynamic>;
      if (rows.isEmpty) return '';
      final surah = (rows.first as List<dynamic>)[0] as int;
      for (final meta in allSurahs) {
        if (meta.number == surah) return meta.nameArabic;
      }
      return '';
    } catch (_) {
      return '';
    }
  }

  void _pickPage() {
    final field = TextEditingController(text: '$_page');
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('اذهب إلى صفحة'),
        content: TextField(
          controller: field,
          autofocus: true,
          keyboardType: TextInputType.number,
          textDirection: TextDirection.ltr,
          decoration: const InputDecoration(hintText: '1 - 604'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('رجوع')),
          FilledButton(
            onPressed: () {
              final page = int.tryParse(field.text.trim());
              Navigator.pop(ctx);
              if (page != null) _jumpTo(page);
            },
            child: const Text('افتح'),
          ),
        ],
      ),
    );
  }

  Widget _khatmaBar(KhatmaPlan plan) => SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
                              : 'ورد اليوم: ${arabicDigits(plan.nextStart)} إلى ${arabicDigits(plan.nextEnd)}',
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 12)),
                ])),
            if (plan.isActive && !plan.wirdDoneToday)
              FilledButton(
                  style: FilledButton.styleFrom(
                      foregroundColor: const Color(0xFF17251E),
                      backgroundColor: const Color(0xFFE4BF71)),
                  onPressed: _page >= plan.nextEnd ? () => _finishWird(plan) : null,
                  child: const Text('أتممت الورد')),
          ]),
        ),
      );
}

/// One printed page, alone on the app's ground: the plate as published, with
/// nothing drawn around it. The page carries its own border and its own page number:
/// the printed page already carries its own border and its own page number.
class MushafPageSheet extends StatefulWidget {
  const MushafPageSheet({required this.page, this.highlight, this.onHighlight});

  final int page;

  /// The one ayah this page draws a band over: the ayah being recited, or the
  /// ayah a tap landed on. Never more than one.
  final AyahRef? highlight;

  /// Called with the ayah a tap resolved to, and with null when the sheet it
  /// opened has gone away.
  final ValueChanged<AyahRef?>? onHighlight;

  @override
  State<MushafPageSheet> createState() => MushafPageSheetState();
}

class MushafPageSheetState extends State<MushafPageSheet> {
  /// What is actually printed on this plate, in fractions of it. The table is
  /// measured from the 604 plates themselves; until it has loaded, and for any
  /// page it does not name, the standard fifteen-line grid is used.
  Rect _plateCrop = PlateCrops.grid;

  AyahMap? _map;
  AyahX? _x;

  /// Pinch to look closer. Pages 1 and 2 open closer than the rest: their
  /// text sits in a small panel, and fitted to the width it comes out about
  /// three quarters the size of a grid page's.
  final TransformationController _zoom = TransformationController();

  @override
  void initState() {
    super.initState();
    AyahMap.load().then((m) {
      if (mounted) setState(() => _map = m);
    }).catchError((_) {});
    AyahX.load().then((m) {
      if (mounted) setState(() => _x = m);
    }).catchError((_) {});
    PlateCrops.load().then((m) {
      if (mounted) setState(() => _plateCrop = m.of(widget.page));
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _zoom.dispose();
    super.dispose();
  }

  Future<void> _open(AyahRef target) async {
    widget.onHighlight?.call(target);
    await AyahActionsSheet.show(context, target);
    if (mounted) widget.onHighlight?.call(null);
  }

  Future<void> _onTapUp(TapUpDetails details, Rect imageRect) async {
    final map = _map;
    if (map == null) return;
    // The sheet shows a crop of the plate, not the whole plate: a tap is a
    // fraction of what is on screen, and the map is in fractions of the plate.
    final fx = (details.localPosition.dx - imageRect.left) / imageRect.width;
    final fy = (details.localPosition.dy - imageRect.top) / imageRect.height;
    if (fx < 0 || fx > 1 || fy < 0 || fy > 1) return;
    final dx = _plateCrop.left + fx * _plateCrop.width;
    final dy = _plateCrop.top + fy * _plateCrop.height;
    final hit = map.hitTest(widget.page, dx, dy);
    if (hit == null) return;
    final one = hit.ref;
    if (one != null) {
      await _open(one);
      return;
    }
    // The line carries more than one ayah. Where the printed page let the
    // split be measured, the position of the finger decides and the reader is
    // not asked anything; only an unmeasured line falls back to the choice.
    final measured = _x?.refAt(widget.page, hit.line, dx);
    if (measured != null) {
      await _open(measured);
      return;
    }
    final picked = await AyahLineChoiceSheet.show(context, hit.candidates);
    if (picked == null || !mounted) return;
    await _open(picked);
  }

  /// The bands the highlighted ayah occupies, in image fractions.
  List<AyahBand> _bands() {
    final ref = widget.highlight;
    final map = _map;
    if (ref == null || map == null) return const [];
    final bands = <AyahBand>[];
    for (final line in map.linesOf(widget.page, ref)) {
      final band = map.bandOf(widget.page, line);
      if (band == null) continue;
      final span = _x?.rangeOf(widget.page, line, ref) ??
          _x?.extentOf(widget.page, line) ??
          const [0.045, 0.96];
      bands.add(AyahBand(line, band[0], band[1], span[0], span[1]));
    }
    return bands;
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(6, 4, 6, 6),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Fit what is printed, not the paper: the plate's margin is what
            // made the page look small, and the crop always contains every
            // mark the plate carries, so nothing is lost by leaving it out.
            final cropW = _plateCrop.width * 1080;
            final cropH = _plateCrop.height * 1545;
            var w = constraints.maxWidth;
            var h = w * cropH / cropW;
            if (h > constraints.maxHeight) {
              h = constraints.maxHeight;
              w = h * cropW / cropH;
            }
            final left = (constraints.maxWidth - w) / 2;
            final top = (constraints.maxHeight - h) / 2;
            final rect = Rect.fromLTWH(left, top, w, h);
            // The plate at the scale the crop is drawn at, then slid so the
            // crop's top-left corner lands on the frame's.
            final imgW = w / _plateCrop.width;
            final imgH = h / _plateCrop.height;
            final bands = _bands();
            // Pinch to look closer. The gesture sits inside the zoomed child,
            // so a tap still arrives in the child's own coordinates and the
            // line under the finger is read the same at any zoom.
            return InteractiveViewer(
              transformationController: _zoom,
              minScale: 1,
              maxScale: 6,
              child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (details) => _onTapUp(details, rect),
              child: Stack(
                children: [
                  Positioned.fromRect(
                    rect: rect,
                    child: ClipRect(
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned(
                            left: -_plateCrop.left * imgW,
                            top: -_plateCrop.top * imgH,
                            width: imgW,
                            height: imgH,
                            child: Image.asset(
                              'assets/mushaf/p${widget.page}.webp',
                              fit: BoxFit.fill,
                              filterQuality: FilterQuality.high,
                              gaplessPlayback: true,
                              errorBuilder: (context, error, stack) => Center(
                                child: Text('الصفحة ${widget.page} مش موجودة',
                                    style: TextStyle(
                                        fontFamily:
                                            AppTypography.arabicUiFontFamily,
                                        color: AppColors.textMuted)),
                              ),
                            ),
                          ),
                          // The band sits on the printed words, not beside
                          // them: the yellow is light enough to read the ayah
                          // through it.
                          for (final band in bands)
                            Positioned(
                              left: (band.x0 - _plateCrop.left) /
                                  _plateCrop.width *
                                  w,
                              top: (band.y0 - _plateCrop.top) /
                                  _plateCrop.height *
                                  h,
                              width: (band.x1 - band.x0) /
                                  _plateCrop.width *
                                  w,
                              height: (band.y1 - band.y0) /
                                  _plateCrop.height *
                                  h,
                              child: IgnorePointer(
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF0C24B)
                                        .withOpacity(0.26),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                        color: const Color(0xFFF0C24B)
                                            .withOpacity(0.55),
                                        width: 1),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            );
          },
        ),
      );
}
