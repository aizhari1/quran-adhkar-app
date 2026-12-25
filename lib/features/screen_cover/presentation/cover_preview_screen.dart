import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/mihrab.dart';

/// Groundwork for the browsing cover, behind a preview route on purpose.
///
/// Nothing in the app links here: a mode that covers the screen while the user
/// scrolls is the user's decision to make, and this screen exists so the plumbing can
/// be exercised before that decision, not after.
class CoverPreviewScreen extends StatefulWidget {
  const CoverPreviewScreen({super.key});

  @override
  State<CoverPreviewScreen> createState() => _CoverPreviewScreenState();
}

class _CoverPreviewScreenState extends State<CoverPreviewScreen> {
  static const _channel = MethodChannel('athkar/screen_cover');

  String _status = 'off';
  bool _usage = false;
  bool _overlay = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      final status = await _channel.invokeMethod<String>('status') ?? 'off';
      final usage = await _channel.invokeMethod<bool>('hasUsageAccess') ?? false;
      final overlay = await _channel.invokeMethod<bool>('hasOverlay') ?? false;
      if (!mounted) return;
      setState(() {
        _status = status;
        _usage = usage;
        _overlay = overlay;
      });
    } on MissingPluginException {
      if (mounted) setState(() => _status = 'unavailable');
    } on PlatformException {
      if (mounted) setState(() => _status = 'unavailable');
    }
  }

  Future<void> _toggle(bool on) async {
    setState(() => _busy = true);
    try {
      await _channel.invokeMethod<String>(on ? 'start' : 'stop');
    } on PlatformException {
      // The service refuses to start without usage access; the card says so.
    }
    await _refresh();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final on = _status == 'on';
    final ready = _usage && _overlay;
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        children: [
          const MihrabHead(
            eyebrow: 'تجربة، مش ميزة',
            title: 'غطاء التصفح',
            height: 210,
          ),
          const SizedBox(height: 14),
          _card(
            title: on ? 'شغّال' : 'مقفول',
            body: on
                ? 'بيغطي الشاشة طول ما فيسبوك أو إنستجرام أو تيك توك في المقدمة.'
                : 'مش شغّال دلوقتي.',
            trailing: Switch(
              value: on,
              onChanged: (_busy || !ready) ? null : _toggle,
            ),
          ),
          const SizedBox(height: 14),
          _permission(
            done: _usage,
            title: 'الوصول للاستخدام',
            body: 'من غيره التطبيق مش عارف إيه اللي في المقدمة، فمش بيغطي حاجة.',
            action: 'افتح الإعدادات',
            onTap: () => _channel.invokeMethod('openUsageSettings'),
          ),
          const SizedBox(height: 10),
          _permission(
            done: _overlay,
            title: 'الرسم فوق التطبيقات',
            body: 'الإذن اللي بيسمح بطبقة فوق الشاشة (نفس إذن كارت الآية).',
            action: 'افتح الإعدادات',
            onTap: () => _channel.invokeMethod('openOverlaySettings'),
          ),
          const SizedBox(height: 18),
          Text(
            'اللي بيحصل فعلاً: طبقة غامقة بتغطي الشاشة، مش بلور حقيقي. '
            'البلور الحقيقي محتاج تصوير شاشة، وتكلفته في '
            'docs/SCREEN_BLUR_FEASIBILITY.md.',
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
              height: 1.7,
            ),
          ),
        ],
      ),
    );
  }

  Widget _card({
    required String title,
    required String body,
    required Widget trailing,
  }) =>
      Container(
        padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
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
                  Text(title, style: AppTypography.titleLarge),
                  const SizedBox(height: 4),
                  Text(body,
                      style: AppTypography.caption
                          .copyWith(color: AppColors.textSecondary)),
                ],
              ),
            ),
            trailing,
          ],
        ),
      );

  Widget _permission({
    required bool done,
    required String title,
    required String body,
    required String action,
    required VoidCallback onTap,
  }) =>
      Container(
        padding: const EdgeInsets.fromLTRB(18, 14, 12, 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Row(
          children: [
            Icon(done ? Icons.check_circle_outline : Icons.error_outline,
                size: 18,
                color: done ? AppColors.success : AppColors.warning),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTypography.bodyLarge),
                  const SizedBox(height: 2),
                  Text(body,
                      style: AppTypography.caption
                          .copyWith(color: AppColors.textSecondary)),
                ],
              ),
            ),
            TextButton(onPressed: done ? null : onTap, child: Text(action)),
          ],
        ),
      );
}
