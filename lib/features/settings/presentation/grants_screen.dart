/// The four things Android and ColorOS can each refuse, in one place.
///
/// A prayer alarm that does not fire is almost never the app's own bug: it is
/// an exact-alarm grant, a full-screen-intent grant, a battery exemption, or
/// ColorOS killing the app in the background. This screen reads each state
/// from the platform when it opens, says plainly which are missing, and opens
/// the screen that grants each one.
///
/// Autostart is the one the app cannot ask for: ColorOS only switches it in its
/// own settings, and on some builds there is no page to open at all. That is
/// written on the row, not hidden.
library;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../data/ayah_overlay.dart';

class GrantsScreen extends StatefulWidget {
  const GrantsScreen({super.key});

  @override
  State<GrantsScreen> createState() => _GrantsScreenState();
}

class _GrantsScreenState extends State<GrantsScreen> {
  bool _loading = true;
  bool _exact = true;
  bool _fullScreen = true;
  bool _battery = true;
  bool _autostartOpened = false;

  /// False when the phone has no Arabic voice, in which case the reminder
  /// before the prayer arrives as a notification only.
  bool _voiceAvailable = true;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final exact = await WakeGrants.exactAlarms();
    final fullScreen = await WakeGrants.fullScreen();
    final battery = await WakeGrants.battery();
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _exact = exact;
      _fullScreen = fullScreen;
      _battery = battery;
      _voiceAvailable = prefs.getBool('prayer_voice_available') ?? true;
      _loading = false;
    });
  }

  Future<void> _open(Future<void> Function() action) async {
    await action();
    // The user comes back from an OS screen; re-read rather than assume.
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('تصاريح المنبّه',
            style: TextStyle(
                fontFamily: AppTypography.arabicUiFontFamily, fontSize: 16)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    'الأذان محتاج أربع حاجات من الموبايل علشان يصحّي الشاشة '
                    'والتطبيق مقفول. اللي مفتوح هنا مقروء من أندرويد دلوقتي، '
                    'مش محفوظ.',
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 12.5,
                        height: 1.7,
                        color: AppColors.textSecondary),
                  ),
                ),
                _GrantTile(
                  title: 'منبّه دقيق (Exact alarms)',
                  detail: 'من غيره أندرويد بيأخّر المنبّه دقايق، وساعات كتير.',
                  granted: _exact,
                  actionLabel: 'افتح الإعداد',
                  onTap: () => _open(WakeGrants.requestExactAlarms),
                ),
                _GrantTile(
                  title: 'شاشة الأذان فوق التطبيقات (Full-screen intent)',
                  detail: 'من غيره الأذان بيوصل كإشعار عادي والشاشة مش بتصحى.',
                  granted: _fullScreen,
                  actionLabel: 'افتح الإعداد',
                  onTap: () => _open(WakeGrants.requestFullScreen),
                ),
                _GrantTile(
                  title: 'استثناء من توفير البطارية',
                  detail: 'أندرويد بيوقف التطبيق في الخلفية لو مش مستثنى.',
                  granted: _battery,
                  actionLabel: 'اطلب الاستثناء',
                  onTap: () => _open(WakeGrants.requestBatteryExemption),
                ),
                if (!_voiceAvailable)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    decoration: BoxDecoration(
                      color: AppColors.cardDark,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.glassBorder),
                    ),
                    child: Text(
                      'الموبايل ده مفيهوش صوت عربي، فالتنبيه اللي قبل الصلاة '
                      'هيوصلك إشعار مكتوب بس. لو عايز الصوت، نزّل صوت عربي من '
                      'إعدادات الكلام في أندرويد.',
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                          fontFamily: AppTypography.arabicUiFontFamily,
                          fontSize: 11.5,
                          height: 1.7,
                          color: AppColors.textSecondary),
                    ),
                  ),
                _GrantTile(
                  title: 'التشغيل التلقائي (ColorOS)',
                  detail: 'ده مفيش كود يقدر ياخده عنك: لازم تفتحه بنفسك من '
                      'إعدادات أوبو. لو مفيش صفحة بتفتح، اتبع المسار المكتوب تحت.',
                  granted: _autostartOpened,
                  grantedLabel: 'اتفتحت صفحة الإعداد',
                  missingLabel: 'بإيدك',
                  actionLabel: 'افتح صفحة ColorOS',
                  onTap: () async {
                    final opened = await WakeGrants.openAutoStart();
                    if (!mounted) return;
                    setState(() => _autostartOpened = opened);
                    if (!opened) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text('مفيش صفحة فتحت. الإعدادات ← التطبيقات ← '
                              'التطبيق ← التشغيل التلقائي، وشيل التقييد.')));
                    }
                  },
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _refresh,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('اقرأ الحالة تاني'),
                ),
              ],
            ),
    );
  }
}

class _GrantTile extends StatelessWidget {
  const _GrantTile({
    required this.title,
    required this.detail,
    required this.granted,
    required this.actionLabel,
    required this.onTap,
    this.grantedLabel = 'مفتوح',
    this.missingLabel = 'ناقص',
  });

  final String title;
  final String detail;
  final bool granted;
  final String actionLabel;
  final VoidCallback onTap;
  final String grantedLabel;
  final String missingLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(title,
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: granted
                      ? AppColors.mutedGold.withOpacity(0.18)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: granted
                          ? AppColors.mutedGold
                          : AppColors.glassBorder),
                ),
                child: Text(granted ? grantedLabel : missingLabel,
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 11,
                        color: granted
                            ? AppColors.mutedGold
                            : AppColors.textSecondary)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(detail,
              style: TextStyle(
                  fontFamily: AppTypography.arabicUiFontFamily,
                  fontSize: 11.5,
                  height: 1.6,
                  color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(onPressed: onTap, child: Text(actionLabel)),
          ),
        ],
      ),
    );
  }
}
