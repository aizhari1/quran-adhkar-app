import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../data/dorar_repository.dart';

/// The online door to the حكم.
///
/// It is a different thing from the six books bundled in the app: those are read
/// offline and carry no verdict, and this asks the Dorar encyclopedia live and
/// returns its own grading. The two are kept apart on purpose, and a search that
/// finds nothing offline does not send a reader here.
class DorarScreen extends ConsumerStatefulWidget {
  const DorarScreen({super.key});

  @override
  ConsumerState<DorarScreen> createState() => _DorarScreenState();
}

class _DorarScreenState extends ConsumerState<DorarScreen> {
  final _field = TextEditingController();
  Timer? _debounce;
  String _query = '';
  bool _searching = false;
  DorarResult? _result;
  DorarFailure? _failure;
  int _run = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _field.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    setState(() {
      _query = value;
      if (value.trim().length < 2) {
        _result = null;
        _failure = null;
        _searching = false;
      }
    });
    _debounce?.cancel();
    final q = value.trim();
    if (q.length < 2) return;
    setState(() => _searching = true);
    _debounce = Timer(const Duration(milliseconds: 400), () => _run2(q));
  }

  Future<void> _run2(String q) async {
    final mine = ++_run;
    try {
      final result = await ref.read(dorarClientProvider).search(q);
      if (!mounted || mine != _run) return;
      setState(() {
        _result = result;
        _failure = null;
        _searching = false;
      });
    } on DorarException catch (e) {
      if (!mounted || mine != _run) return;
      setState(() {
        _result = null;
        _failure = e.kind;
        _searching = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الموسوعة الحديثية')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: [
          _SearchField(
            controller: _field,
            onChanged: _onChanged,
            onClear: () {
              _field.clear();
              _onChanged('');
            },
            query: _query,
          ),
          const SizedBox(height: 14),
          if (_query.trim().length < 2 && !_searching)
            const _Intro()
          else if (_searching)
            const _Line(text: 'يسأل الدرر السنية…')
          else if (_failure != null) ...[
            if (_failure == DorarFailure.noToken) ...[
              const _Intro(),
              const SizedBox(height: 6),
            ],
            _Failure(kind: _failure!),
          ]
          else if (_result != null) ...[
            if (_result!.hits.isEmpty)
              const _Line(text: 'لا نتيجة في الموسوعة بهذه الكلمات.')
            else ...[
              Text(
                _result!.returned >= 10
                    ? '${arabicDigits(_result!.returned)} نتائج، وهي حدّ '
                        'الاستجابة الواحدة. ضيّق الكلمات لترى غيرها.'
                    : '${arabicDigits(_result!.returned)} نتيجة',
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 12.5,
                    height: 1.7,
                    color: AppColors.textSecondary),
              ),
              const SizedBox(height: 10),
              for (final hit in _result!.hits) ...[
                _HitCard(hit: hit),
                const SizedBox(height: 10),
              ],
            ],
          ],
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onClear,
    required this.query,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final String query;

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        onChanged: onChanged,
        style: TextStyle(
            fontFamily: AppTypography.arabicUiFontFamily,
            fontSize: 14,
            color: AppColors.textPrimary),
        decoration: InputDecoration(
          hintText: 'ابحث في الموسوعة الحديثية',
          hintStyle: TextStyle(
              fontFamily: AppTypography.arabicUiFontFamily,
              fontSize: 13,
              color: AppColors.textSecondary.withOpacity(0.8)),
          prefixIcon: Center(widthFactor: 1, heightFactor: 1, child: AppIconView(AppIcon.search, size: 20, color: AppColors.textSecondary)),
          suffixIcon: query.isEmpty
              ? null
              : IconButton(
                  icon: Icon(Icons.close, size: 18, color: AppColors.textSecondary),
                  onPressed: onClear,
                ),
          filled: true,
          fillColor: AppColors.glassFill,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide(color: AppColors.glassBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide(color: AppColors.glassBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide(color: AppColors.mutedGold),
          ),
        ),
      );
}

class _Intro extends StatelessWidget {
  const _Intro();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        decoration: BoxDecoration(
          color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'حكم الحديث من الموسوعة الحديثية',
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary),
            ),
            const SizedBox(height: 9),
            Text(
              'بحث حيّ في أحاديث «الدرر السنية»: يعيد نصّ الحديث وراويه '
              'والمحدِّث والمصدر وخلاصة حكمه. يحتاج اتصالًا بالإنترنت، '
              'ويعمل على عشرة أحاديث في المرة الواحدة.',
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 12.5,
                  height: 1.8,
                  color: AppColors.textSecondary),
            ),
          ],
        ),
      );
}

class _Line extends StatelessWidget {
  const _Line({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(6, 14, 6, 14),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
              fontFamily: AppTypography.arabicUiFontFamily,
              fontSize: 13,
              height: 1.8,
              color: AppColors.textSecondary),
        ),
      );
}

class _Failure extends StatelessWidget {
  const _Failure({required this.kind});

  final DorarFailure kind;

  @override
  Widget build(BuildContext context) {
    final text = switch (kind) {
      DorarFailure.noToken =>
        'لم يُفعَّل هذا الباب بعد: الدرر السنية ترسل مفتاحًا بعد مراجعة طلب '
            'الوصول، وبغير مفتاح لا يعيد البحث شيئًا.',
      DorarFailure.offline =>
        'يحتاج اتصالًا بالإنترنت. الكتب الستة تعمل بلا اتصال، وهذا الباب على '
            'الشبكة.',
      DorarFailure.tokenInvalid =>
        'المفتاح غير صالح أو أُلغي. يُطلب مفتاح جديد من الدرر السنية.',
      DorarFailure.notEntitled =>
        'الحساب لا يملك صلاحية هذه الخدمة عند الدرر السنية.',
      DorarFailure.invalidRequest =>
        'الطلب غير مقبول: الكلمات من حرفين إلى مائتي حرف.',
      DorarFailure.rateLimited =>
        'تجاوزنا حد الطلبات في الدقيقة عند الدرر السنية. انتظر قليلًا ثم أعد '
            'المحاولة.',
      DorarFailure.serviceDown =>
        'خدمة البحث عند الدرر السنية متوقفة مؤقتًا. حاول بعد قليل.',
      DorarFailure.unknown => 'تعذّر إتمام البحث. حاول بعد قليل.',
    };
    return _Line(text: text);
  }
}

class _HitCard extends StatelessWidget {
  const _HitCard({required this.hit});

  final DorarHit hit;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
        decoration: BoxDecoration(
          color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              hit.text,
              textAlign: TextAlign.right,
              style: TextStyle(
                  fontFamily: AppTypography.quranFontFamily,
                  fontSize: 20,
                  height: 1.95,
                  color: AppColors.textPrimary),
            ),
            const SizedBox(height: 10),
            Text(
              'الراوي: ${hit.narrator} · المحدِّث: ${hit.muhaddith}',
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 12,
                  color: AppColors.textSecondary),
            ),
            const SizedBox(height: 4),
            Text(
              // Brackets around the number: a dot between a dot and a digit
              // reads as a zero in RTL («١ ·» looked like «١٠»).
              '${hit.source} (${arabicDigits(hit.pageOrNumber)})'
              '${hit.grade.isEmpty ? '' : ' · ${hit.grade}'}',
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.mutedGold),
            ),
            if (hit.takhrij.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                hit.takhrij,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 12,
                    height: 1.8,
                    color: AppColors.textSecondary),
              ),
            ],
            const SizedBox(height: 10),
            Container(height: 1, color: AppColors.glassBorder),
            const SizedBox(height: 8),
            // Their terms require the source to be named and its page linked
            // wherever a result is shown.
            Row(
              children: [
                Text(
                  'المصدر: الدرر السنية',
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary),
                ),
                const Spacer(),
                if (hit.url.isNotEmpty)
                  InkWell(
                    onTap: () => launchUrl(Uri.parse(hit.url),
                        mode: LaunchMode.externalApplication),
                    child: Text(
                      hit.url,
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                          fontFamily: AppTypography.arabicUiFontFamily,
                          fontSize: 12,
                          decoration: TextDecoration.underline,
                          color: AppColors.mutedGold),
                    ),
                  ),
              ],
            ),
          ],
        ),
      );
}
