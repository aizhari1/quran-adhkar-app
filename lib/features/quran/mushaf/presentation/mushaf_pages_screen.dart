import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/format/arabic_numbers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/back_text_button.dart';
import '../../data/last_page.dart';
import '../../data/recitation_repository.dart';
import '../../khatma/presentation/khatma_screen.dart';
import '../../reciters/data/surah_reciters.dart';
import 'mushaf_reader_screen.dart';

/// The printed Madinah page, as printed: 604 pages of the KFGQPC Madinah mushaf
/// rendered by Sakina (light set, 1080×2160), shown one page at a time inside a
/// frame the app draws itself.
///
/// Page images rather than a per-page font: the font route needs a newer Flutter
/// than this project pins, and the images are the plate itself rather than
/// something imitating it. The cost is the APK size, and it is in the report.
///
/// This is the reader the app opens at /mushaf. What the text reader carried
/// (page audio, the bookmark, the last page he was on, the khatma bar) is here
/// too, and the text reader itself stays reachable from the menu so nothing is
/// lost: see [_openTextReader].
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

  /// The text reader is not gone: it is where the tafsir sheet, the surah and
  /// juz pickers and the page type size live, and it opens on the page he is
  /// looking at.
  void _openTextReader() => context.push('/mushaftext?page=$_page');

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
              if (value == 'text') _openTextReader();
              if (value == 'jump') _pickPage();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'jump', child: Text('اذهب إلى صفحة')),
              PopupMenuItem(value: 'text', child: Text('المصحف بالخط')),
            ],
          ),
        ],
      ),
      bottomNavigationBar: plan == null ? null : _khatmaBar(plan),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: PageView.builder(
          controller: _controller,
          // An Arabic book advances to the left, the way the print does.
          reverse: true,
          itemCount: pageCount,
          onPageChanged: (i) {
            _stopAudio();
            setState(() => _page = i + 1);
            ref.read(lastPageProvider.notifier).save(i + 1);
          },
          itemBuilder: (context, i) => _PageSheet(page: i + 1),
        ),
      ),
    );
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

/// One printed page inside the frame the app draws: two gold rules with a band
/// of paper between them and a star at each corner, so the page reads as a page
/// in a border rather than an image in a box, on both themes.
class _PageSheet extends StatelessWidget {
  const _PageSheet({required this.page});
  final int page;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 2),
        child: Column(
          children: [
            Expanded(
              child: _Frame(
                child: Image.asset(
                  'assets/mushaf/p$page.png',
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                  gaplessPlayback: true,
                  errorBuilder: (context, error, stack) => Center(
                    child: Text('الصفحة $page مش موجودة',
                        style: TextStyle(
                            fontFamily: AppTypography.arabicUiFontFamily,
                            color: AppColors.textMuted)),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 4, top: 2),
              child: Text(
                'الصفحة ${arabicDigits(page)}',
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 11,
                    color: AppColors.textMuted),
              ),
            ),
          ],
        ),
      );
}

class _Frame extends StatelessWidget {
  const _Frame({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _FramePainter(
          gold: AppColors.mutedGold,
          mat: AppColors.isDark
              ? const Color(0xFF1F251C)
              : const Color(0xFFEFE5C9),
          paper: AppColors.isDark ? const Color(0xFF12180F) : Colors.white,
        ),
        child: Padding(
          // The mount the page sits in. Wide enough that the rules and the corner
          // stars read as a border at phone width instead of a hairline box.
          padding: const EdgeInsets.all(17),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: ColoredBox(color: Colors.white, child: child),
          ),
        ),
      );
}

class _FramePainter extends CustomPainter {
  _FramePainter({required this.gold, required this.mat, required this.paper});

  final Color gold;
  final Color mat;
  final Color paper;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final outer = RRect.fromRectAndRadius(
        rect.deflate(1), const Radius.circular(13));

    // The mount, in a paper tone of its own so the plate reads as mounted and
    // not as an image dropped on the app's ground.
    canvas.drawRRect(outer, Paint()..color = mat);

    // The outer rule: heavy enough to hold the eye at 390.
    canvas.drawRRect(
        outer,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..color = gold.withOpacity(0.9));

    // A second, finer rule inside it, the way a printed border is doubled.
    final innerRect = rect.deflate(7.5);
    canvas.drawRRect(
        RRect.fromRectAndRadius(innerRect, const Radius.circular(8)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = gold.withOpacity(0.55));

    // A star at each corner of the inner rule, sitting on the mount, and a small
    // one at the middle of the top and bottom bands: the same eight-point star
    // the app draws elsewhere, not a borrowed ornament.
    for (final c in <Offset>[
      innerRect.topLeft,
      innerRect.topRight,
      innerRect.bottomLeft,
      innerRect.bottomRight,
    ]) {
      _star(canvas, c, 9.0);
    }
    _star(canvas, Offset(size.width / 2, 5.2), 5.4);
    _star(canvas, Offset(size.width / 2, size.height - 5.2), 5.4);
  }

  /// An eight-point star: a square with a second one turned 45° over it.
  void _star(Canvas canvas, Offset centre, double radius) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final angle = -math.pi / 2 + i * math.pi / 4;
      final r = i.isEven ? radius : radius * 0.52;
      final point =
          centre + Offset(math.cos(angle) * r, math.sin(angle) * r);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    // Paper under the star so it stands off the mount, then the gold itself.
    canvas.drawPath(
        path,
        Paint()
          ..color = paper
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.4);
    canvas.drawPath(path, Paint()..color = gold.withOpacity(0.92));
  }

  @override
  bool shouldRepaint(_FramePainter old) =>
      old.gold != gold || old.mat != mat || old.paper != paper;
}
