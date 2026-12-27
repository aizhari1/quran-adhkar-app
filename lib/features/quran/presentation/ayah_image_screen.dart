import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_typography.dart';
import '../data/quran_text.dart';
import '../data/share_ayah.dart';
import '../data/tafsir_repository.dart';
import '../data/surah_metadata.dart';

/// The ayah as a picture, in the app's own colours, with the reference on it.
/// Made to be shared: nothing but the ayah, its reference, and the app's mark.
class AyahImageScreen extends StatefulWidget {
  const AyahImageScreen({super.key});

  @override
  State<AyahImageScreen> createState() => _AyahImageScreenState();
}

class _AyahImageScreenState extends State<AyahImageScreen> {
  final GlobalKey _card = GlobalKey();
  bool _busy = false;

  /// The ayah on the card. Empty until one is passed in or chosen here, which
  /// is what stops the screen from quietly showing the same line every time.
  /// The ayah on the card, as one value: text and citation cannot drift apart.
  ShareAyah? _cardAyah;

  /// Which ayah this is, when it is known, so its tafsir can be shown under it.
  int? _surah;
  int? _ayah;
  String? _tafsir;

  /// The whole mushaf, flattened once, so the picker can list a surah's ayat.
  List<(int, int, String)>? _all;
  int? _pickingSurah;
  bool _resolved = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_resolved) return;
    _resolved = true;
    final q = GoRouterState.of(context).uri.queryParameters;
    final text = q['t'];
    final s = int.tryParse(q['s'] ?? '');
    final a = int.tryParse(q['a'] ?? '');
    // A citation is never taken from the URL: it is derived from the surah and
    // the number the text arrived with, so a link cannot pair one ayah's words
    // with another ayah's reference.
    if (text != null && text.trim().isNotEmpty && s != null && a != null) {
      _cardAyah = ShareAyah(surah: s, ayah: a, text: text);
      _surah = s;
      _ayah = a;
      _loadTafsir(s, a);
      return;
    }
    // Opened without an ayah: let the user pick one instead of inventing a default.
    _loadMushaf();
  }

  Future<void> _loadMushaf() async {
    final raw = jsonDecode(await rootBundle.loadString('assets/quran/quran.json'))
        as List<dynamic>;
    final flat = <(int, int, String)>[];
    for (final page in raw) {
      for (final a in page as List<dynamic>) {
        final ayah = a as List<dynamic>;
        flat.add((ayah[0] as int, ayah[1] as int, joinBrokenWords(ayah[2] as String)));
      }
    }
    if (!mounted) return;
    setState(() => _all = flat);
  }

  void _choose(int surah, int ayah, String text) {
    setState(() {
      _cardAyah = ShareAyah(surah: surah, ayah: ayah, text: text);
      _pickingSurah = null;
      _surah = surah;
      _ayah = ayah;
      _tafsir = null;
    });
    _loadTafsir(surah, ayah);
  }

  /// The tafsir is bundled, so this is a local read and never a network call.
  Future<void> _loadTafsir(int surah, int ayah) async {
    try {
      final text =
          await TafsirRepository().forAyah(surah, ayah, TafsirSource.muyassar);
      if (!mounted || _surah != surah || _ayah != ayah) return;
      setState(() => _tafsir = text);
    } catch (_) {}
  }

  /// Drawn at 3x so the text stays sharp once it lands in a chat app.
  Future<File?> _capture() async {
    final boundary = _card.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) return null;
    final image = await boundary.toImage(pixelRatio: 3);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    if (bytes == null) return null;
    final dir = await getExternalStorageDirectory() ??
        await getApplicationDocumentsDirectory();
    final file = File(
        '${dir.path}/adhkar-ayah-${DateTime.now().millisecondsSinceEpoch}.png');
    await file.writeAsBytes(bytes.buffer.asUint8List());
    return file;
  }

  Future<void> _share() async {
    setState(() => _busy = true);
    try {
      final file = await _capture();
      if (file == null) throw StateError('no image');
      await SharePlus.instance.share(ShareParams(files: [XFile(file.path)]));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('مقدرتش أجهّز الصورة')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      final file = await _capture();
      if (file == null) throw StateError('no image');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('اتحفظت: ${file.path.split('/').last}')));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('مقدرتش أحفظ الصورة')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cardAyah == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('الآية كصورة'),
          leading: _pickingSurah == null
              ? null
              : BackButton(onPressed: () => setState(() => _pickingSurah = null)),
        ),
        body: _picker(),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('الآية كصورة'),
        actions: [
          TextButton(
            onPressed: () => setState(() {
              _cardAyah = null;
              _pickingSurah = null;
              if (_all == null) _loadMushaf();
            }),
            style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFE7C77E)),
            child: const Text('تغيير الآية'),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: RepaintBoundary(key: _card, child: _cardView()),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _busy ? null : _share,
                      icon: const AppIconView(AppIcon.share, size: 18),
                      label: const Text('شارك'),
                      style: FilledButton.styleFrom(
                          backgroundColor: AppColors.deepEmerald,
                          foregroundColor: AppColors.cream,
                          padding: const EdgeInsets.symmetric(vertical: 14)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : _save,
                      icon: const Icon(Icons.download_outlined, size: 18),
                      label: const Text('احفظ'),
                      style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textPrimary,
                          padding: const EdgeInsets.symmetric(vertical: 14)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _picker() {
    final all = _all;
    if (all == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_pickingSurah == null) {
      return ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: allSurahs.length,
        itemBuilder: (context, i) {
          final surah = allSurahs[i];
          return ListTile(
            leading: Text(arabicDigits(surah.number)),
            title: Text(surah.nameArabic),
            subtitle: Text('${arabicDigits(surah.ayahCount)} آية'),
            onTap: () => setState(() => _pickingSurah = surah.number),
          );
        },
      );
    }
    final ayat = all.where((a) => a.$1 == _pickingSurah).toList();
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: ayat.length,
      itemBuilder: (context, i) {
        final ayah = ayat[i];
        return ListTile(
          leading: Text(arabicDigits(ayah.$2)),
          title: Text(
            ayah.$3,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontFamily: 'ScheherazadeNew', fontSize: 20),
          ),
          onTap: () => _choose(ayah.$1, ayah.$2, ayah.$3),
        );
      },
    );
  }

  /// The picture itself: fixed 4:5 so it looks the same in every chat app.
  Widget _cardView() {
    final share = _cardAyah;
    if (share == null) return const SizedBox.shrink();
    return AyahShareCard(ayah: share, tafsir: _tafsir);
  }
}

class AyahShareCard extends StatelessWidget {
  const AyahShareCard({
    super.key,
    required this.ayah,
    this.tafsir,
  });

  /// The ayah and its citation, as one value. There is no way to pass a
  /// reference that does not belong to this text.
  final ShareAyah ayah;
  final String? tafsir;

  String get text => ayah.text;
  String get reference => ayah.reference;

  /// Tried in order; the first that fits is used.
  static const List<double> tafsirSizes = [13, 12.5, 12, 11.5, 11, 10.5, 10];

  /// The smallest size still readable when the picture is seen as a thumbnail
  /// in a chat list, which is where most people meet it. Below this the tafsir
  /// stops being legible, so it is dropped rather than shrunk further.
  static const double tafsirFloor = 10;

  static const double _tafsirLineHeight = 1.9;

  /// The size to set [tafsir] at so that it fits [maxHeight] at [width], or null
  /// when even the floor does not fit and it should be left off.
  static double? tafsirSizeFor(String tafsir, double width, double maxHeight) {
    for (final size in tafsirSizes) {
      final painter = TextPainter(
        text: TextSpan(
          text: tafsir,
          style: TextStyle(
            fontFamily: 'IBMPlexSansArabic',
            fontSize: size,
            height: _tafsirLineHeight,
          ),
        ),
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.center,
      )..layout(maxWidth: width);
      if (painter.height <= maxHeight) return size;
    }
    return null;
  }

  /// The height [value] takes when laid out at [style] across [width], measured
  /// the way the renderer measures it.
  static double _heightOf(String value, TextStyle style, double width) {
    final painter = TextPainter(
      text: TextSpan(text: value, style: style),
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
    )..layout(maxWidth: width);
    return painter.height;
  }

  /// Sizes the ayah may be set at, largest first. The card picks the largest
  /// one that fits the room it has, so a long ayah is set smaller instead of
  /// running past the edge.
  static const List<double> ayahSizes = [27, 25, 23, 21, 19, 17, 15];

  /// The size to set [value] at so that it fits [maxHeight] across [width], or
  /// the smallest size when nothing fits — the card grows for that case rather
  /// than clipping.
  static double ayahSizeFor(String value, double width, double maxHeight) {
    for (final size in ayahSizes) {
      final h = _heightOf(value, ayahStyle.copyWith(fontSize: size), width);
      if (h <= maxHeight) return size;
    }
    return ayahSizes.last;
  }

  static const TextStyle ayahStyle = TextStyle(
    fontFamily: 'ScheherazadeNew',
    fontSize: 27,
    height: 2.0,
    color: Color(0xFFEFEBE0),
  );

  static const double _padTop = 40;
  static const double _padBottom = 26;
  static const double _padSide = 28;
  static const double _footerHeight = 14;
  static const double _tafsirChrome = 14 + 4 + 16; // gap, gap, label

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, outer) {
        final cardWidth = outer.maxWidth;
        final innerWidth = cardWidth - _padSide * 2;
        final referenceStyle = AppTypography.ui(AppTypography.labelSize,
            color: const Color(0xFFD9B569));
        final referenceHeight =
            _heightOf(reference, referenceStyle, innerWidth);
        // Every part of the card is measured, and the height is their sum plus
        // the padding and the fixed gaps. Estimating a share of the card is
        // what clipped a long ayah twice; this cannot be short of the truth.
        final shownTafsir = (tafsir ?? '').trim();
        final tafsirBlock = shownTafsir.isEmpty
            ? 0.0
            : 14 + // gap
                4 + // gap
                16 + // label
                _heightOf(
                    shownTafsir,
                    const TextStyle(
                        fontFamily: 'IBMPlexSansArabic',
                        fontSize: 10,
                        height: _tafsirLineHeight),
                    innerWidth);
        final ayahAtFloor = _heightOf(
            text, ayahStyle.copyWith(fontSize: ayahSizes.last), innerWidth);
        final needed = _padTop +
            _padBottom +
            12 + // gap above the ayah
            ayahAtFloor +
            14 + // gap
            1 + // rule
            12 + // gap
            referenceHeight +
            tafsirBlock +
            20 + // gap above the footer
            26 + // wordmark
            2 + // gap
            16 + // app name
            60; // slack, so rounding can never clip the last line
        final cardHeight =
            needed > cardWidth * 5 / 4 ? needed : cardWidth * 5 / 4;
        return SizedBox(
          width: cardWidth,
          height: cardHeight,
          child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [Color(0xFF1B2A20), Color(0xFF0C120E)],
            ),
          ),
          child: LayoutBuilder(builder: (context, constraints) {
            final width = constraints.maxWidth - _padSide * 2;
            // What the card actually has left for the tafsir, measured, not
            // budgeted: everything else on the card is laid out first, and the
            // remainder is the room. A share of the card would have been a guess
            // and would clip on a long ayah.
            // The ayah is measured and set to the largest size that fits the
            // room the rest of the card leaves it. A fixed size is what clipped
            // the last line of a long ayah.
            // The room the ayah has is the card's height minus everything that
            // is not the ayah — the same sum the card was sized from.
            final ayahRoom = constraints.maxHeight - (needed - ayahAtFloor);
            final ayahSize = ayahSizeFor(text, width, ayahRoom);
            final ayahHeight =
                _heightOf(text, ayahStyle.copyWith(fontSize: ayahSize), width);
            final referenceHeight = _heightOf(reference,
                AppTypography.ui(AppTypography.labelSize,
                    color: const Color(0xFFD9B569)), width);
            final room = constraints.maxHeight -
                _padTop -
                _padBottom -
                ayahHeight -
                14 - // gap
                1 - // rule
                12 - // gap
                referenceHeight -
                _footerHeight -
                12; // gap above the footer
            final shown = (tafsir ?? '').trim();
            final size = shown.isEmpty
                ? null
                : tafsirSizeFor(shown, width, room - _tafsirChrome);
            return Stack(
              children: [
                Positioned(
                  left: -40,
                  top: -40,
                  child: CustomPaint(
                      size: const Size(150, 150),
                      painter: _StarPainter(
                          AppColors.mutedGold.withOpacity(0.10))),
                ),
                Positioned(
                  right: -30,
                  bottom: -50,
                  child: CustomPaint(
                      size: const Size(120, 120),
                      painter: _StarPainter(
                          AppColors.mutedGold.withOpacity(0.07))),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                      _padSide, _padTop, _padSide, _padBottom),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.max,
                    children: [
                      const SizedBox(height: 12),
                      // Measured, not squeezed: a Flexible here let the
                      // spacers take the room the text needed, and the text was
                      // clipped inside its own box instead of the card growing.
                      Text(
                        text,
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.center,
                        style: ayahStyle.copyWith(fontSize: ayahSize),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        width: 46,
                        height: 1,
                        color: AppColors.mutedGold.withOpacity(0.7),
                      ),
                      const SizedBox(height: 12),
                      Text(reference,
                          style: AppTypography.ui(AppTypography.labelSize,
                              color: const Color(0xFFD9B569))),
                      if (size != null) ...[
                        const SizedBox(height: 14),
                        Text(
                          shown,
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'IBMPlexSansArabic',
                            fontSize: size,
                            height: _tafsirLineHeight,
                            color: const Color(0xFFC9C6BA),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text('التفسير الميسر',
                            style: AppTypography.ui(AppTypography.captionSize,
                                color: const Color(0xFF8B927F))),
                      ],
                      const SizedBox(height: 20),
                      // The mark, not a decoration: the wordmark from the
                      // artwork, and the app's name under it in the gold. The
                      // star that used to sit here is gone, like every other
                      // one in the app.
                      Image.asset('assets/images/wordmark.png',
                          height: 26, fit: BoxFit.contain),
                      const SizedBox(height: 2),
                      Text('مدكر',
                          style: AppTypography.ui(AppTypography.captionSize,
                              color: const Color(0xFFD9B569))),
                    ],
                  ),
                ),
              ],
            );
          }),
          ),
        );
      });
}

class _StarPainter extends CustomPainter {
  _StarPainter(this.color);
  final Color color;

  /// A pair of rings behind the ayah. The star it used to draw is gone from
  /// the app; the quiet ornament stays.
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.012
      ..color = color;
    final centre = size.center(Offset.zero);
    canvas.drawCircle(centre, size.width / 2, paint);
    canvas.drawCircle(centre, size.width / 3.1, paint);
  }

  @override
  bool shouldRepaint(_StarPainter old) => old.color != color;
}
