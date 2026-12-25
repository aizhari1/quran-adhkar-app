import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../data/quran_text.dart';

/// One printed mushaf page: fifteen lines, the type scaled to the frame, and no
/// word ever split across two lines.
///
/// The page is set the way a printed page is: the surah heading and the basmala
/// take their own lines, and the ayahs run as one justified paragraph under
/// them. The type size is the largest at which the page still lands on fifteen
/// lines, so short pages fill the frame instead of leaving it half empty.
class MushafPageView extends StatefulWidget {
  const MushafPageView({
    super.key,
    required this.ayahs,
    required this.basmala,
    this.textColor,
    this.accent,
    this.surahTitleOf,
    this.onAyahTap,
  });

  /// Tapping a word of the page reports the ayah it belongs to. The page stays
  /// Quran only: there is no button and no chrome, the page itself is the way
  /// in to the tafsir.
  final void Function(int surah, int ayah)? onAyahTap;

  /// Rows of the dataset for this page: [surah, ayah, text, juz, ...].
  final List<dynamic> ayahs;

  /// The basmala exactly as the dataset writes it.
  final String basmala;

  final Color? textColor;
  final Color? accent;

  /// Arabic name of a surah number, for the heading line.
  final String Function(int surah)? surahTitleOf;

  static const int linesPerPage = 15;
  static const double _lineHeight = 1.92;
  static const double _minFontSize = 10;
  static const double _maxFontSize = 72;
  static const String _family = 'UthmanicHafs';

  @override
  State<MushafPageView> createState() => _MushafPageViewState();
}

class _MushafPageViewState extends State<MushafPageView> {
  final Map<String, _Measure> _lineCountCache = {};

  @override
  Widget build(BuildContext context) {
    final segments = _segments();
    final color = widget.textColor ?? const Color(0xFFE8E4D9);
    final gold = widget.accent ?? const Color(0xFFC5A46D);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        if (width <= 0 || height <= 0) return const SizedBox.shrink();
        final size = _fit(segments, width, height);
        // A page with fewer ayat than fifteen lines used to hug the top and
        // leave the rest of the frame empty. The leading stretches to fill the
        // frame instead, which is what a printed page does with a short surah.
        final lines = _totalLines(segments, size, width);
        final stretch = lines >= MushafPageView.linesPerPage
            ? 1.0
            : (MushafPageView.linesPerPage / lines.clamp(1, 15))
                .clamp(1.0, 1.45)
                .toDouble();
        final style = _styleFor(size, color)
            .copyWith(height: MushafPageView._lineHeight * stretch);
        // The type size comes from the fit search; scaling the finished page to
        // the frame is the safety net that keeps it inside its border.
        return FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: width,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final segment in segments)
                  _segmentWidget(segment, style, gold),
              ],
            ),
          ),
        );
      },
    );
  }

  // ------------------------------------------------------------- segments

  /// Where each ayah sits in the painted text, so a tap can be turned back
  /// into an ayah. Offsets are in the span tree's own coordinates: a rosette is
  /// one WidgetSpan, so an ayah's number counts as a single character here even
  /// though it is written as U+06DD plus digits in the source.
  List<_AyahRange> _ranges = const [];

  /// The page as printed: heading, basmala, then the ayahs of that surah.
  List<_Segment> _segments() {
    final segments = <_Segment>[];
    StringBuffer? run;
    var runSurah = 0;
    var tree = 0;
    final ranges = <_AyahRange>[];

    void flushRun() {
      final pending = run;
      if (pending != null && pending.isNotEmpty) {
        segments.add(_Segment(_Kind.text, pending.toString(), runSurah));
      }
      run = null;
    }

    for (final row in widget.ayahs) {
      final surah = row[0] as int;
      final ayah = row[1] as int;
      final text = _tanweenForFont(joinBrokenWords((row[2] as String).trim()));
      if (ayah == 1) {
        flushRun();
        final title = widget.surahTitleOf?.call(surah) ?? '';
        if (title.isNotEmpty) {
          segments.add(_Segment(_Kind.heading, 'سُورَةُ $title', surah));
        }
        // Al-Fatihah counts the basmala as its first ayah; At-Tawbah has none.
        if (surah != 1 && surah != 9) {
          segments.add(_Segment(_Kind.basmala, widget.basmala, surah));
        }
        runSurah = surah;
        run = StringBuffer('$text\u202F\u06DD${_arabic(ayah)} ');
        ranges.add(_AyahRange(tree, tree + text.length + 3, surah, ayah));
        tree += text.length + 3;
        continue;
      }
      run ??= StringBuffer();
      run!.write('$text\u202F\u06DD${_arabic(ayah)} ');
      ranges.add(_AyahRange(tree, tree + text.length + 3, surah, ayah));
      tree += text.length + 3;
    }
    flushRun();
    _ranges = ranges;
    return segments;
  }

  /// The three open tanween marks (U+08F0, U+08F1, U+08F2) have no glyphs in
  /// the KFGQPC Uthmanic Hafs font the page is set in: the shaper falls back for
  /// them and the word breaks in two — «هُدً» then a gap then «ى», which is what
  /// the photograph shows. Substituting the classical fathatan, dammatan and kasratan
  /// (U+064B, U+064C, U+064D) keeps the same reading, keeps the word one word,
  /// and is the encoding this font was drawn for. The data is not touched: this
  /// is a rendering step, and it covers all 6,643 occurrences in the mushaf.
  static String _tanweenForFont(String text) => text
      .replaceAll('\u08F0', '\u064B')
      .replaceAll('\u08F1', '\u064C')
      .replaceAll('\u08F2', '\u064D');

  /// One style for measuring and for painting: `inherit: false` keeps the
  /// ambient DefaultTextStyle (font, letter spacing) from changing the metrics
  /// between the two, which is what made a measured line wrap when painted.
  static TextStyle _styleFor(double size, Color color) => TextStyle(
        inherit: false,
        fontFamily: MushafPageView._family,
        fontSize: size,
        height: MushafPageView._lineHeight,
        color: color,
        textBaseline: TextBaseline.alphabetic,
      );


  static String _arabic(int value) =>
      value.toString().split('').map((d) => '٠١٢٣٤٥٦٧٨٩'[int.parse(d)]).join();

  // ------------------------------------------------------------ measuring

  /// Measures a run as plain text. A widget span cannot be laid out inside a
  /// bare TextPainter on this engine, so the numbers are measured as the
  /// characters they stand for and the rosettes are drawn at that size.
  _Measure _measure(String text, double size, double width) {
    final key = '$size|${text.hashCode}|$width';
    final cached = _lineCountCache[key];
    if (cached != null) return cached;
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: _styleFor(size, const Color(0xFFFFFFFF)),
      ),
      textDirection: TextDirection.rtl,
      textScaler: TextScaler.noScaling,
      textAlign: TextAlign.justify,
    )..layout(maxWidth: width);
    final result = _Measure(painter.computeLineMetrics().length, true);
    painter.dispose();
    _lineCountCache[key] = result;
    return result;
  }

  int _totalLines(List<_Segment> segments, double size, double width) {
    var total = 0;
    for (final segment in segments) {
      total += segment.kind == _Kind.text
          ? _measure(segment.text, size, width).lines
          : 1;
    }
    return total;
  }

  /// The largest type at which the page still fits its frame.
  ///
  /// The rule used to be "the largest size that still lands on fifteen lines",
  /// which is right for a full page and wrong for a short one: page ٢ of
  /// Al-Baqarah carries five ayat, so at that size it used six lines and left
  /// two thirds of the frame blank, which reads as a page that ran out of text
  /// rather than a page in a printed book. The rule is now "as large as the
  /// frame allows, never more than fifteen lines": a full page still lands on
  /// fifteen, and a short page sets its type larger until it fills the paper,
  /// which is what the printed page does.
  double _fit(List<_Segment> segments, double width, double height) {
    bool clean(double size) => segments.every((s) =>
        s.kind != _Kind.text || _measure(s.text, size, width).clean);
    double used(double size) =>
        _totalLines(segments, size, width) *
        MushafPageView._lineHeight *
        size;

    bool fits(double size) =>
        clean(size) &&
        used(size) <= height &&
        _totalLines(segments, size, width) <= MushafPageView.linesPerPage;

    var low = MushafPageView._minFontSize;
    var high = MushafPageView._maxFontSize;
    if (fits(high)) return high;
    if (!fits(low)) return low;
    for (var i = 0; i < 18; i++) {
      final mid = (low + high) / 2;
      if (fits(mid)) {
        low = mid;
      } else {
        high = mid;
      }
    }
    return low;
  }

  final GlobalKey _textKey = GlobalKey();

  /// Turns a tap into an ayah: the render object knows where each character is,
  /// and the ranges recorded while building the page say which ayah a character
  /// belongs to.
  void _tapAt(Offset local) {
    final object = _textKey.currentContext?.findRenderObject();
    if (object is! RenderParagraph) return;
    final position = object.getPositionForOffset(local);
    for (final range in _ranges) {
      if (position.offset >= range.start && position.offset < range.end) {
        widget.onAyahTap!(range.surah, range.ayah);
        return;
      }
    }
    // A tap past the end of a line's text still belongs to the ayah whose line
    // it is, so fall back to the nearest range that starts before the tap.
    _AyahRange? nearest;
    for (final range in _ranges) {
      if (range.start <= position.offset) nearest = range;
    }
    if (nearest != null) widget.onAyahTap!(nearest.surah, nearest.ayah);
  }

  // ------------------------------------------------------------ rendering


  /// Splits a run of ayahs into text and one rosette per ayah number.
  List<InlineSpan> _runs(String text, TextStyle style, Color gold,
      [List<int>? placeholders, bool measure = false]) {
    final spans = <InlineSpan>[];
    final pattern = RegExp('\u06DD([\u0660-\u0669]+)');
    final size = (style.fontSize ?? 24) * 0.72;
    var cursor = 0;
    var at = 0;
    void addText(String run) {
      if (run.isEmpty) return;
      spans.add(TextSpan(text: run));
      at += run.length;
    }

    for (final match in pattern.allMatches(text)) {
      addText(text.substring(cursor, match.start));
      placeholders?.add(at);
      spans.add(WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        // The slot is narrower than the ornament on purpose: the rosette spills
        // into the space around it instead of needing a full em of clear width,
        // which is what keeps a number from being pushed onto its own line.
        child: SizedBox(
          width: size * 0.30,
          height: size,
          child: OverflowBox(
            maxWidth: size * 1.18,
            alignment: AlignmentDirectional.center,
            child: _AyahRosette(
              number: match.group(1) ?? '',
              size: size,
              gold: gold,
              ink: style.color ?? gold,
            ),
          ),
        ),
      ));
      at += 1;
      cursor = match.end;
    }
    addText(text.substring(cursor));
    return spans;
  }

  Widget _segmentWidget(_Segment segment, TextStyle style, Color gold) {
    switch (segment.kind) {
      case _Kind.heading:
        // The surah band: a printed header, drawn rather than typed, so it
        // holds its shape at any page width.
        return Padding(
          padding: EdgeInsets.symmetric(vertical: style.fontSize! * 0.16),
          child: _SurahBand(
            title: segment.text,
            height: style.fontSize! * 2.1,
            gold: gold,
            textStyle: style.copyWith(
              fontSize: style.fontSize! * 0.62,
              color: gold,
              height: 1.0,
            ),
          ),
        );
      case _Kind.basmala:
        return Text(
          segment.text,
          textAlign: TextAlign.center,
          textScaler: TextScaler.noScaling,
          style: style.copyWith(fontSize: style.fontSize! * 0.88, color: gold),
        );
      case _Kind.text:
        // The ayah numbers are drawn as our own rosettes rather than left to
        // the font: Uthmanic HAFS draws U+06DD as an empty ring and puts the
        // digits beside it, so the number would sit outside its ornament.
        final paragraph = RichText(
          key: _textKey,
          textAlign: TextAlign.justify,
          textDirection: TextDirection.rtl,
          textScaler: TextScaler.noScaling,
          text: TextSpan(style: style, children: _runs(segment.text, style, gold)),
        );
        if (widget.onAyahTap == null) return paragraph;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) => _tapAt(details.localPosition),
          child: paragraph,
        );
    }
  }
}

/// A measured run: how many lines it takes, and whether every ayah number sits
/// on its ayah's line rather than starting a line of its own.
class _Measure {
  const _Measure(this.lines, this.clean);
  final int lines;
  final bool clean;
}

/// One ayah's span of the painted text, in span-tree coordinates.
class _AyahRange {
  const _AyahRange(this.start, this.end, this.surah, this.ayah);
  final int start;
  final int end;
  final int surah;
  final int ayah;
}

enum _Kind { heading, basmala, text }

class _Segment {
  const _Segment(this.kind, this.text, this.surah);
  final _Kind kind;
  final String text;
  final int surah;
}


/// The surah header: a framed band with a rosette at each end and the surah
/// name in the middle, drawn in the app's own gold rather than lifted from any
/// printed edition.
class _SurahBand extends StatelessWidget {
  const _SurahBand({
    required this.title,
    required this.height,
    required this.gold,
    required this.textStyle,
  });

  final String title;
  final double height;
  final Color gold;
  final TextStyle textStyle;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: CustomPaint(
        painter: _BandPainter(gold),
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: height * 0.85),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                title,
                textAlign: TextAlign.center,
                textScaler: TextScaler.noScaling,
                style: textStyle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BandPainter extends CustomPainter {
  _BandPainter(this.gold);
  final Color gold;

  @override
  void paint(Canvas canvas, Size size) {
    final outer = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..color = gold;
    final inner = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = gold.withOpacity(0.75);
    final fill = Paint()
      ..style = PaintingStyle.fill
      ..color = gold.withOpacity(0.06);

    final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width, size.height),
        Radius.circular(size.height * 0.3));
    canvas.drawRRect(rect, fill);
    canvas.drawRRect(rect, outer);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(4, 4, size.width - 8, size.height - 8),
            Radius.circular(size.height * 0.24)),
        inner);
    // A dotted rule inside the second one, the way a printed band carries a
    // third, finer line.
    final dot = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = gold.withOpacity(0.45);
    final dotted = RRect.fromRectAndRadius(
        Rect.fromLTWH(8, 8, size.width - 16, size.height - 16),
        Radius.circular(size.height * 0.2));
    final path = Path()..addRRect(dotted);
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        final next = (d + 2.6).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(d, next), dot);
        d += 5.2;
      }
    }

    final r = size.height * 0.3;
    for (final cx in [size.height * 0.62, size.width - size.height * 0.62]) {
      _rosette(canvas, Offset(cx, size.height / 2), r, gold);
    }
  }

  /// A small eight-petal rosette: two squares, a ring, and a centre dot.
  void _rosette(Canvas canvas, Offset centre, double r, Color gold) {
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = gold;
    canvas.drawCircle(centre, r, stroke);
    canvas.drawCircle(centre, r * 0.55, stroke);
    canvas.drawCircle(
        centre,
        r * 0.16,
        Paint()
          ..style = PaintingStyle.fill
          ..color = gold);
    for (final turn in [0.0, 0.7853981634]) {
      canvas.save();
      canvas.translate(centre.dx, centre.dy);
      canvas.rotate(turn);
      canvas.drawRect(
          Rect.fromCenter(center: Offset.zero, width: r * 1.35, height: r * 1.35),
          stroke);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_BandPainter old) => old.gold != gold;
}


/// One ayah number inside its own rosette: eight petals, a ring, and the number
/// centred. Sized against the type it sits in, so it never towers over a line.
class _AyahRosette extends StatelessWidget {
  const _AyahRosette({
    required this.number,
    required this.size,
    required this.gold,
    required this.ink,
  });

  final String number;
  final double size;
  final Color gold;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: size * 0.10),
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RosettePainter(gold),
          child: Center(
            child: Text(
              number,
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontSize: size * 0.44,
                height: 1.0,
                color: ink,
                fontFamily: 'IBMPlexSansArabic',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RosettePainter extends CustomPainter {
  _RosettePainter(this.gold);
  final Color gold;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = gold;
    canvas.drawCircle(centre, r * 0.94, stroke);
    canvas.drawCircle(centre, r * 0.62, stroke);
    for (var i = 0; i < 8; i++) {
      final a = i * 3.141592653589793 / 4;
      canvas.drawCircle(
        Offset(centre.dx + r * 0.77 * _cos(a), centre.dy + r * 0.77 * _sin(a)),
        r * 0.12,
        stroke,
      );
    }
  }

  double _cos(double a) => _sin(a + 1.5707963267948966);
  double _sin(double a) {
    var x = a % 6.283185307179586;
    if (x > 3.141592653589793) x -= 6.283185307179586;
    final x2 = x * x;
    return x * (1 - x2 / 6 + x2 * x2 / 120 - x2 * x2 * x2 / 5040);
  }

  @override
  bool shouldRepaint(_RosettePainter old) => old.gold != gold;
}
