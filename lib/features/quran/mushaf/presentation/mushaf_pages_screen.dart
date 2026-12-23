import 'dart:async';

import 'package:flutter/material.dart';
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

class _MushafPagesScreenState extends ConsumerState<MushafPagesScreen> {
  static const int pageCount = 604;

  late final PageController _controller =
      PageController(initialPage: widget.initialPage.clamp(1, pageCount) - 1);
  late int _page = widget.initialPage.clamp(1, pageCount);

  AudioPlayer? _player;
  StreamSubscription<PlaybackEvent>? _audioEvents;
  bool _loadingAudio = false;
  bool _playingAudio = false;
  int _audioRequest = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(lastPageProvider.notifier).save(_page);
    });
  }

  @override
  void dispose() {
    _stopAudio(updateUi: false);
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
    if (events != null) unawaited(events.cancel());
    if (player != null) unawaited(player.dispose());
    if (updateUi && mounted && (_loadingAudio || _playingAudio)) {
      setState(() {
        _loadingAudio = false;
        _playingAudio = false;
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

  @override
  Widget build(BuildContext context) {
    final marked = ref.watch(bookmarksProvider).contains(_page);
    final plans = ref.watch(khatmaProvider).plans;
    final plan = plans.where((p) => p.id == widget.khatmaId).firstOrNull;

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        leading: const BackTextButton(),
        leadingWidth: 96,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('المصحف · صفحة ${arabicDigits(_page)}'),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.search, size: 22),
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
            onSelected: (value) {
              if (value == 'jump') _pickPage();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'jump', child: Text('اذهب إلى صفحة')),
            ],
          ),
        ],
      ),
      bottomNavigationBar: plan == null ? null : _khatmaBar(plan),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
          controller: _controller,
          // Left is forward: he reads by pushing the page away to the left, so
          // the next page is the one that comes from the right. This is the
          // printed reader only; the rest of the app's navigation is untouched.
          reverse: false,
          itemCount: pageCount,
          onPageChanged: (i) {
            _stopAudio();
            setState(() => _page = i + 1);
            ref.read(lastPageProvider.notifier).save(i + 1);
          },
                itemBuilder: (context, i) => _PageSheet(page: i + 1),
              ),
            ),
            if (_loadingAudio || _playingAudio) _audioBar(),
          ],
        ),
      ),
    );
  }

  /// The recitation bar: shown while the page is loading or playing, so the
  /// player lives on the page he is reading instead of on a screen of its own.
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
    final pages = ref.read(mushafProvider).valueOrNull;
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
/// nothing drawn around it. He asked for it without a frame and he is right:
/// the printed page already carries its own border and its own page number.
class _PageSheet extends StatefulWidget {
  const _PageSheet({required this.page});
  final int page;

  @override
  State<_PageSheet> createState() => _PageSheetState();
}

class _PageSheetState extends State<_PageSheet> {
  AyahMap? _map;

  @override
  void initState() {
    super.initState();
    AyahMap.load().then((m) {
      if (mounted) setState(() => _map = m);
    }).catchError((_) {});
  }

  Future<void> _onTapUp(TapUpDetails details, Rect imageRect) async {
    final map = _map;
    if (map == null) return;
    final dx = (details.localPosition.dx - imageRect.left) / imageRect.width;
    final dy = (details.localPosition.dy - imageRect.top) / imageRect.height;
    if (dx < 0 || dx > 1 || dy < 0 || dy > 1) return;
    final hit = map.hitTest(widget.page, dx, dy);
    if (hit == null) return;
    final one = hit.ref;
    if (one != null) {
      AyahActionsSheet.show(context, one);
      return;
    }
    final picked = await AyahLineChoiceSheet.show(context, hit.candidates);
    if (picked == null || !mounted) return;
    AyahActionsSheet.show(context, picked);
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(6, 4, 6, 6),
        child: LayoutBuilder(
          builder: (context, constraints) {
            const ratio = 1080 / 2160;
            var w = constraints.maxWidth;
            var h = w / ratio;
            if (h > constraints.maxHeight) {
              h = constraints.maxHeight;
              w = h * ratio;
            }
            final left = (constraints.maxWidth - w) / 2;
            final top = (constraints.maxHeight - h) / 2;
            final rect = Rect.fromLTWH(left, top, w, h);
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (details) => _onTapUp(details, rect),
              child: Stack(
                children: [
                  Positioned(
                    left: left,
                    top: top,
                    width: w,
                    height: h,
                    child: Image.asset(
                      'assets/mushaf/p${widget.page}.webp',
                      fit: BoxFit.fill,
                      filterQuality: FilterQuality.high,
                      gaplessPlayback: true,
                      errorBuilder: (context, error, stack) => Center(
                        child: Text('الصفحة ${widget.page} مش موجودة',
                            style: TextStyle(
                                fontFamily: AppTypography.arabicUiFontFamily,
                                color: AppColors.textMuted)),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );
}
