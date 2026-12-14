import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/glass.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/quran_text.dart';
import '../data/recitation_repository.dart';
import '../data/tafsir_repository.dart';
import '../data/surah_metadata.dart';

/// One ayah, given room. The ayah is the subject, so it gets the largest type in
/// the app and a glass panel of its own; the reference and the letter count sit
/// under it as one quiet line, the tafsir follows, and the controls are pills at
/// the bottom with a single accent action.
class AyahScreen extends StatefulWidget {
  const AyahScreen({super.key, this.surah, this.ayah});

  /// Which ayah to open on. Both null means the screen picks one itself.
  final int? surah;
  final int? ayah;

  @override
  State<AyahScreen> createState() => _AyahScreenState();
}

class _AyahScreenState extends State<AyahScreen> {
  List<(int, int, String)> _ayahs = const [];
  int _index = 0;
  bool _loading = true;
  final _player = AudioPlayer();
  Reciter _reciter = reciters.first;
  bool _playing = false;
  bool _resolving = false;

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  /// Streams the ayah from the reciter's file on the Quran.com CDN. Nothing is
  /// downloaded into the app: their terms allow streaming, not redistribution.
  Future<void> _togglePlay() async {
    if (_playing) {
      await _player.stop();
      if (mounted) setState(() => _playing = false);
      return;
    }
    final ayah = _ayahs[_index];
    setState(() => _resolving = true);
    final url = await RecitationRepository().urlFor(_reciter.id, ayah.$1, ayah.$2);
    if (!mounted) return;
    if (url == null) {
      setState(() => _resolving = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('التلاوة مش متاحة دلوقتي، جرّب تاني')));
      return;
    }
    try {
      await _player.setUrl(url);
      await _player.play();
      if (!mounted) return;
      setState(() {
        _playing = true;
        _resolving = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _resolving = false);
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('التلاوة مش متاحة دلوقتي')));
    }
  }

  Future<void> _pickReciter() async {
    final picked = await showModalBottomSheet<Reciter>(
      context: context,
      backgroundColor: AppColors.cardDark,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 10),
          children: [
            for (final r in reciters)
              ListTile(
                title: Text('${r.name} — ${r.style}',
                    textDirection: TextDirection.rtl,
                    style: AppTypography.ui(AppTypography.bodySize,
                        weight: r.id == _reciter.id
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: AppColors.textPrimary)),
                trailing: r.egyptian
                    ? Text('مصر',
                        style: AppTypography.ui(AppTypography.captionSize,
                            color: AppColors.mutedGold))
                    : null,
                onTap: () => Navigator.pop(context, r),
              ),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    await _player.stop();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('reciter_id', picked.id);
    if (!mounted) return;
    setState(() {
      _reciter = picked;
      _playing = false;
    });
  }

  @override
  void initState() {
    super.initState();
    _load();
    _loadReciter();
  }

  Future<void> _loadReciter() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getInt('reciter_id');
    if (id == null) return;
    final match = reciters.where((r) => r.id == id);
    if (match.isEmpty || !mounted) return;
    setState(() => _reciter = match.first);
  }

  Future<void> _load() async {
    final raw = jsonDecode(await rootBundle.loadString('assets/quran/quran.json'))
        as List<dynamic>;
    final flat = <(int, int, String)>[];
    for (final page in raw) {
      for (final a in page as List<dynamic>) {
        final ayah = a as List<dynamic>;
        flat.add((ayah[0] as int, ayah[1] as int, joinBrokenWords(ayah[2] as String)));
      }
    }
    // An explicit ayah from the route wins, so a widget tap or an ayah card
    // opens exactly the ayah that was on screen and not a different one.
    var start = -1;
    final wantSurah = widget.surah;
    final wantAyah = widget.ayah;
    if (wantSurah != null && wantAyah != null) {
      start = flat.indexWhere((a) => a.$1 == wantSurah && a.$2 == wantAyah);
    }
    // فَاذْكُرُونِي أَذْكُرْكُمْ opens the screen: short, and it is a dhikr.
    if (start < 0) start = flat.indexWhere((a) => a.$1 == 2 && a.$2 == 152);
    if (start < 0) start = 0;
    if (!mounted) return;
    setState(() {
      _ayahs = flat;
      _index = start;
      _loading = false;
    });
  }

  void _move(int delta) {
    final next = _index + delta;
    if (next < 0 || next >= _ayahs.length) return;
    setState(() => _index = next);
  }

  /// Letters only: the diacritics and the small marks are not letters, and the
  /// spaces are not either. Saying which rule is used matters, because a count
  /// that silently includes harakat would be double.
  int get _letters {
    final text = _ayahs[_index].$3;
    var count = 0;
    for (final rune in text.runes) {
      final isMark = (rune >= 0x064B && rune <= 0x065F) ||
          rune == 0x0670 ||
          (rune >= 0x06D6 && rune <= 0x06ED) ||
          rune == 0x0640;
      final isSpace = rune == 0x20;
      if (!isMark && !isSpace) count++;
    }
    return count;
  }

  Widget _rule() => Container(
        height: 1,
        color: AppColors.mutedGold.withOpacity(0.45),
      );



  @override
  Widget build(BuildContext context) {
    final ayah = _loading ? null : _ayahs[_index];
    final surahName = ayah == null ? '' : surahByNumber(ayah.$1).nameArabic;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(
              surahName: surahName,
              onShare: ayah == null
                  ? null
                  : () {
                      final text = ayah.$3;
                      final reference = '$surahName ${arabicDigits(ayah.$2)}';
                      final here = _ayahs[_index];
                      context.push('/ayahimage'
                          '?t=${Uri.encodeComponent(text)}'
                          '&r=${Uri.encodeComponent(reference)}'
                          '&s=${here.$1}&a=${here.$2}');
                    },
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 14),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight - 18),
                  child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    GlassSurface(
                      radius: 30,
                      blur: 24,
                      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                      child: Column(
                        children: [
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 320),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            transitionBuilder: (child, animation) => FadeTransition(
                              opacity: animation,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0, 0.04),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              ),
                            ),
                            child: Column(
                              key: ValueKey(_index),
                              children: [
                                Row(
                                  children: [
                                    Expanded(child: _rule()),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10),
                                      child: Text(
                                        ayah == null
                                            ? ''
                                            : 'سورة ${surahByNumber(ayah.$1).nameArabic}',
                                        style: TextStyle(
                                          fontFamily: 'ScheherazadeNew',
                                          fontSize: 18,
                                          color: AppColors.mutedGold,
                                        ),
                                      ),
                                    ),
                                    Expanded(child: _rule()),
                                  ],
                                ),
                                const SizedBox(height: 18),
                                if (ayah != null)
                                  Text(
                                    ayah.$3,
                                    textAlign: TextAlign.center,
                                    textDirection: TextDirection.rtl,
                                    style: TextStyle(
                                      fontFamily: AppTypography.quranFontFamily,
                                      fontSize: 34,
                                      height: 1.9,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                const SizedBox(height: 14),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      'سورة $surahName • ${arabicDigits(ayah?.$2 ?? 0)}',
                                      style: AppTypography.ui(
                                          AppTypography.labelSize,
                                          color: AppColors.textSecondary,
                                          weight: FontWeight.w600),
                                    ),
                                    const SizedBox(width: 10),
                                    Container(
                                      width: 3,
                                      height: 3,
                                      decoration: BoxDecoration(
                                        color: AppColors.mutedGold,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      '${arabicDigits(_letters)} حرفًا',
                                      style: AppTypography.ui(
                                          AppTypography.labelSize,
                                          color: AppColors.mutedGold),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              Expanded(child: _rule()),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                                child: AppIconView(AppIcon.star,
                                    size: 11,
                                    color: AppColors.mutedGold.withOpacity(0.7)),
                              ),
                              Expanded(child: _rule()),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _TafsirBlock(
                            surah: ayah?.$1 ?? 1,
                            ayah: ayah?.$2 ?? 1,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _Controls(
                      onPrev: () => _move(-1),
                      onNext: () => _move(1),
                      canPrev: _index > 0,
                      canNext: !_loading && _index < _ayahs.length - 1,
                      playing: _playing,
                      busy: _resolving,
                      reciter: _reciter,
                      onPlay: _togglePlay,
                      onPickReciter: _pickReciter,
                    ),
                  ],
                  ),
                ),
              ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.surahName, this.onShare});

  final String surahName;
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
      child: Row(
        children: [
          _CircleButton(
            icon: AppIcon.back,
            onTap: () => context.canPop() ? context.pop() : context.go('/home'),
          ),
          const Spacer(),
          Text(
            surahName.isEmpty ? 'آية' : 'سورة $surahName',
            style: AppTypography.ui(AppTypography.titleSize,
                weight: FontWeight.w600, color: AppColors.textPrimary),
          ),
          const Spacer(),
          _CircleButton(icon: AppIcon.share, onTap: onShare ?? () {}),
        ],
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({required this.icon, required this.onTap});

  final AppIcon icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.glassFill,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: AppIconView(icon, size: 18, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}

/// The tafsir is not in the app yet, so the block says so instead of showing
/// invented words about the Quran.
class _TafsirBlock extends StatefulWidget {
  const _TafsirBlock({required this.surah, required this.ayah});

  final int surah;
  final int ayah;

  @override
  State<_TafsirBlock> createState() => _TafsirBlockState();
}

class _TafsirBlockState extends State<_TafsirBlock> {
  String? _text;
  bool _loading = true;
  TafsirSource _source = TafsirSource.muyassar;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(_TafsirBlock old) {
    super.didUpdateWidget(old);
    if (old.surah != widget.surah || old.ayah != widget.ayah) _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    _source = parseTafsirSource(prefs.getString(tafsirSourceKey));
    if (_source == TafsirSource.off) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    setState(() => _loading = true);
    final text =
        await TafsirRepository().forAyah(widget.surah, widget.ayah, _source);
    if (!mounted) return;
    setState(() {
      _text = text;
      _loading = false;
    });
  }

  Future<void> _setSource(TafsirSource source) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(tafsirSourceKey, tafsirSourceId(source));
    await _load();
  }

  String get _label => _source == TafsirSource.ibnKathir
      ? 'تفسير ابن كثير'
      : 'التفسير الميسر';

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            AppIconView(AppIcon.quran, size: 15, color: AppColors.mutedGold),
            const SizedBox(width: 6),
            Text(_label,
                style: AppTypography.ui(AppTypography.labelSize,
                    weight: FontWeight.w600, color: AppColors.textSecondary)),
            const Spacer(),
            // Labelled, not a bare "more" mark: three dots at this size read as
            // a stray ellipsis rather than a menu.
            PopupMenuButton<TafsirSource>(
              onSelected: _setSource,
              color: AppColors.cardDark,
              tooltip: 'اختار التفسير',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('المصدر',
                      style: AppTypography.ui(AppTypography.captionSize,
                          color: AppColors.textMuted)),
                  const SizedBox(width: 4),
                  AppIconView(AppIcon.chevron,
                      size: 14, color: AppColors.textMuted, strokeWidth: 1.5),
                ],
              ),
              itemBuilder: (context) => const [
                PopupMenuItem(
                    value: TafsirSource.muyassar, child: Text('الميسر')),
                PopupMenuItem(
                    value: TafsirSource.ibnKathir, child: Text('ابن كثير')),
                PopupMenuItem(value: TafsirSource.off, child: Text('إخفاء')),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_loading)
          // Nothing is drawn while the tafsir loads: a lone ellipsis read as a
          // stray line of text sitting above the label.
          const SizedBox(height: 2)
        else if (_text == null)
          Text('التفسير مش متاح دلوقتي، هيتحمّل لما النت يرجع.',
              textDirection: TextDirection.rtl,
              style: AppTypography.ui(AppTypography.bodySize,
                  color: AppColors.textMuted, height: 1.9))
        else
          Text(
            _text!,
            textDirection: TextDirection.rtl,
            style: AppTypography.ui(AppTypography.bodyLargeSize,
                color: AppColors.textSecondary, height: 2.0),
          ),
        if (!_loading && _text != null) ...[
          const SizedBox(height: 10),
          Text(
            _source == TafsirSource.ibnKathir
                ? 'المصدر: تفسير ابن كثير، من Quran.com'
                : 'المصدر: التفسير الميسر — مجمع الملك فهد',
            textDirection: TextDirection.rtl,
            style: AppTypography.ui(AppTypography.captionSize,
                color: AppColors.textMuted),
          ),
        ],
      ],
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.onPrev,
    required this.onNext,
    required this.canPrev,
    required this.canNext,
    required this.playing,
    required this.busy,
    required this.reciter,
    required this.onPlay,
    required this.onPickReciter,
  });

  final VoidCallback onPrev;
  final VoidCallback onNext;
  final bool canPrev;
  final bool canNext;
  final bool playing;
  final bool busy;
  final Reciter reciter;
  final VoidCallback onPlay;
  final VoidCallback onPickReciter;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _Pill(
          icon: AppIcon.back,
          label: 'السابقة',
          onTap: canPrev ? onPrev : null,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _Pill(
            icon: playing ? AppIcon.stop : AppIcon.play,
            label: busy ? '…' : 'تلاوة ${reciter.name.split(' ').first}',
            accent: true,
            onTap: busy ? null : onPlay,
          ),
        ),
        const SizedBox(width: 8),
        _Pill(
          icon: AppIcon.mic,
          label: 'القارئ',
          onTap: onPickReciter,
        ),
        const SizedBox(width: 8),
        _Pill(
          icon: AppIcon.next,
          label: 'التالية',
          onTap: canNext ? onNext : null,
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.icon,
    required this.label,
    this.onTap,
    this.accent = false,
  });

  final AppIcon icon;
  final String label;
  final VoidCallback? onTap;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final fill = accent
        ? (enabled ? AppColors.deepEmerald : AppColors.softEmerald.withOpacity(0.35))
        : AppColors.glassFill;
    final ink = accent
        ? AppColors.cream
        : (enabled ? AppColors.textPrimary : AppColors.textMuted);
    return Opacity(
      opacity: enabled ? 1 : 0.65,
      child: Material(
        color: fill,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIconView(icon, size: 16, color: ink),
                const SizedBox(width: 7),
                Text(label,
                    style: AppTypography.ui(AppTypography.labelSize,
                        weight: FontWeight.w600, color: ink)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
