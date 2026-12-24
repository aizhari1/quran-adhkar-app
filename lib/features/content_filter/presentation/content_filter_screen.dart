import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/mihrab.dart';
import '../data/content_filter_controller.dart';

/// The switch for the device-wide filter.
///
/// The wording on this screen is the product: a filter that promises more than
/// it does is worse than no filter, because the person relying on it stops
/// watching. So the screen says what it blocks, what it cannot, and why Android
/// shows a key icon while it runs.
class ContentFilterScreen extends StatefulWidget {
  const ContentFilterScreen({super.key});

  @override
  State<ContentFilterScreen> createState() => _ContentFilterScreenState();
}

class _ContentFilterScreenState extends State<ContentFilterScreen> {
  final _controller = ContentFilterController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onChanged);
    _controller.refresh();
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _toggle(bool want) async {
    if (_busy) return;
    setState(() => _busy = true);
    if (want) {
      final ok = await _controller.turnOn();
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('من غير إذن الـVPN مفيش فلتر. تقدر تسمح بيه من الإعدادات.'),
        ));
      }
    } else {
      await _controller.turnOff();
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final state = _controller.state;
    return Scaffold(
      body: Stack(
        children: [
          ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        children: [
          const MihrabHead(
            eyebrow: 'على مستوى التليفون',
            title: 'حجب المحتوى',
            height: 214,
          ),
          const SizedBox(height: 16),
          _SwitchCard(state: state, busy: _busy, onChanged: _toggle),
          const SizedBox(height: 20),
          _Section(
            title: 'بيحجب إيه',
            body: [
              'النطاقات الإباحية المعروفة، في كل التطبيقات والمتصفحات، لأن كل '
                  'تطبيق بيسأل عن النطاق قبل ما يتصل.',
              'الشغل كله على الجهاز: استعلامات DNS بتتمرر لمُحلِّل عائلي '
                  'بيرفض النطاقات دي قبل ما أي تطبيق يوصلها.',
            ],
          ),
          const SizedBox(height: 16),
          _Section(
            title: 'مش بيحجب إيه',
            body: [
              'الاتصال بعنوان IP على طول، من غير اسم نطاق.',
              'تطبيق بيستخدم DNS خاص بيه أو مشفّر — استعلاماته مش بتعدي علينا.',
              'محتوى جوّه موقع مسموح: فيسبوك وتويتر ويوتيوب مش نطاقات إباحية، '
                  'واللي بيتنشر جوّاهم مش بيتفلتر هنا.',
              'لو شغّلت VPN تاني، أندرويد بيقفل واحد بس، فبنسكت وإحنا بنقولك.',
            ],
          ),
          const SizedBox(height: 16),
          _Section(
            title: 'ليه أندرويد بيطلب إذن VPN',
            body: [
              'ده الطريق الوحيد اللي بيسمح لتطبيق يفلتر الترافيك بتاع تطبيق تاني. '
                  'الإذن بيتاخد مرة واحدة، وأندرويد بيعرض علامة مفتاح طول ما الفلتر '
                  'شغّال، وإنت اللي بتقفله من هنا أو من إعدادات النظام.',
              'الفلتر ما بيبعتش موقعك ولا أي حاجة عنك لأي حد؛ هو بس بيوجّه أسئلة '
                  'الأسماء لمُحلِّل عائلي.',
            ],
          ),
        ],
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 6, top: 6),
                child: IconButton(
                  icon: const Icon(Icons.arrow_forward),
                  color: AppColors.textSecondary,
                  tooltip: 'رجوع',
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SwitchCard extends StatelessWidget {
  const _SwitchCard({
    required this.state,
    required this.busy,
    required this.onChanged,
  });

  final ContentFilterState state;
  final bool busy;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final on = state != ContentFilterState.off;
    final label = switch (state) {
      ContentFilterState.on => 'شغّال',
      ContentFilterState.waiting => 'متوقف مؤقتاً — الإذن مش موجود',
      ContentFilterState.off => 'مقفول',
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 14, 18),
      decoration: BoxDecoration(
        color: AppColors.glassFill,
                    boxShadow: AppColors.cardShadow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: AppTypography.titleLarge
                        .copyWith(color: AppColors.textPrimary)),
                const SizedBox(height: 4),
                Text(
                  on
                      ? 'الفلتر بيمشي في كل التطبيقات على التليفون.'
                      : 'مفيش فلتر على التليفون دلوقتي.',
                  style: AppTypography.caption
                      .copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          Switch(value: on, onChanged: busy ? null : onChanged),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.body});

  final String title;
  final List<String> body;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: AppTypography.labelLarge.copyWith(color: AppColors.mutedGold)),
        const SizedBox(height: 8),
        for (final line in body)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(line,
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.6,
                )),
          ),
      ],
    );
  }
}
