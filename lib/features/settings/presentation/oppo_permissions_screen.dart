import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/mihrab.dart';

/// The one-time setup ColorOS needs before an alarm app is allowed to wake the
/// phone on time.
///
/// Oppo's ColorOS kills background alarms and revokes auto-start unless the user
/// allows it, so a prayer alarm that is correct in the app still arrives late.
/// This screen is the shortest honest path: the settings that matter, the system
/// screen for each where ColorOS exposes one, and the exact tap path written out
/// where it does not.
class OppoPermissionsScreen extends StatefulWidget {
  const OppoPermissionsScreen({super.key});

  @override
  State<OppoPermissionsScreen> createState() => _OppoPermissionsScreenState();
}

class _OppoPermissionsScreenState extends State<OppoPermissionsScreen> {
  static const _channel = MethodChannel('athkar/overlay');

  bool _batteryFree = false;
  bool _exact = true;
  bool _autoStartOpened = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      final battery = await _channel.invokeMethod<bool>('ignoringBattery') ?? false;
      final exact = await _channel.invokeMethod<bool>('canExactAlarms') ?? true;
      if (!mounted) return;
      setState(() {
        _batteryFree = battery;
        _exact = exact;
      });
    } on MissingPluginException {
      // Tests and desktop: nothing to ask the platform.
    } on PlatformException {
      // Same.
    }
  }

  Future<void> _call(String method) async {
    try {
      final opened = await _channel.invokeMethod<bool>(method);
      if (method == 'openAutoStart' && mounted) {
        setState(() => _autoStartOpened = opened ?? false);
      }
    } on PlatformException {
      if (mounted) setState(() => _autoStartOpened = false);
    }
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        children: [
          const MihrabHead(
            eyebrow: 'أوبو / ColorOS',
            title: 'خلي الأذان يوصل في وقته',
            height: 232,
          ),
          const SizedBox(height: 6),
          Text(
            'ColorOS بيوقف المنبهات اللي في الخلفية إلا لو سمحت له. حاجتين بس، '
            'مرة واحدة، وخلاص.',
            style: AppTypography.bodyMedium
                .copyWith(color: AppColors.textSecondary, height: 1.6),
          ),
          const SizedBox(height: 18),
          _Step(
            number: '١',
            title: 'التشغيل التلقائي',
            body: 'من غيره التطبيق مش بيرجع يشتغل لوحده بعد ما النظام يقفله.',
            done: null,
            action: 'افتح الإعداد',
            onTap: () => _call('openAutoStart'),
            fallback: _autoStartOpened
                ? null
                : 'لو مفتحش: الإعدادات ← التطبيقات ← إدارة التطبيقات ← القرآن والأذكار '
                    '← التشغيل التلقائي ← اسمح.',
          ),
          const SizedBox(height: 12),
          _Step(
            number: '٢',
            title: 'عدم تقييد استهلاك البطارية',
            body: 'لازم التطبيق يفضل شغّال في الخلفية عشان المنبه يضرب.',
            done: _batteryFree,
            action: _batteryFree ? 'متظبط' : 'افتح الإعداد',
            onTap: () => _call('requestBattery'),
            fallback: _batteryFree
                ? null
                : 'لو مفتحش: الإعدادات ← البطارية ← استهلاك البطارية ← القرآن والأذكار '
                    '← اسمح بالنشاط في الخلفية.',
          ),
          const SizedBox(height: 12),
          _Step(
            number: '٣',
            title: 'المنبهات الدقيقة',
            body: 'من غيرها أندرويد بيأخّر المنبه لحد دقيقة أو أكتر.',
            done: _exact,
            action: _exact ? 'متظبط' : 'افتح الإعداد',
            onTap: () => _call('requestExactAlarms'),
            fallback: _exact
                ? null
                : 'لو مفتحش: الإعدادات ← التطبيقات ← القرآن والأذكار ← المنبهات '
                    'والتذكيرات ← اسمح.',
          ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.number,
    required this.title,
    required this.body,
    required this.done,
    required this.action,
    required this.onTap,
    this.fallback,
  });

  final String number;
  final String title;
  final String body;
  final bool? done;
  final String action;
  final VoidCallback onTap;
  final String? fallback;

  @override
  Widget build(BuildContext context) {
    final ok = done == true;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: ok ? AppColors.mutedGold.withOpacity(0.5) : AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(number,
                  style: AppTypography.ui(13,
                      weight: FontWeight.w600, color: AppColors.mutedGold)),
              const SizedBox(width: 10),
              Expanded(child: Text(title, style: AppTypography.bodyLarge)),
              if (ok)
                Icon(Icons.check_circle_outline,
                    size: 18, color: AppColors.mutedGold)
              else
                TextButton(onPressed: onTap, child: Text(action)),
            ],
          ),
          const SizedBox(height: 4),
          Text(body,
              style: AppTypography.caption
                  .copyWith(color: AppColors.textSecondary, height: 1.6)),
          if (fallback != null) ...[
            const SizedBox(height: 8),
            Text(fallback!,
                style: AppTypography.caption.copyWith(
                    color: AppColors.textMuted, height: 1.7)),
          ],
        ],
      ),
    );
  }
}
