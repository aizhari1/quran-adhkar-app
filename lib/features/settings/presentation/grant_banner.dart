/// One line on the home screen when the phone is withholding something the
/// adhan needs.
///
/// A late adhan is invisible until it fails: nothing on the phone says "this
/// alarm will be late". So the state is read from the platform, and while any
/// grant is missing the line stays, with the screen that fixes it one tap away.
/// It disappears on its own once everything is on.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../data/ayah_overlay.dart';

class GrantBanner extends StatefulWidget {
  const GrantBanner({super.key});

  @override
  State<GrantBanner> createState() => _GrantBannerState();
}

class _GrantBannerState extends State<GrantBanner> {
  bool _missing = false;
  String _what = '';

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    bool exact = true, full = true, battery = true;
    try {
      exact = await WakeGrants.exactAlarms();
      full = await WakeGrants.fullScreen();
      battery = await WakeGrants.battery();
    } catch (_) {
      return;
    }
    if (!mounted) return;
    final parts = <String>[
      if (!exact) 'المنبّه الدقيق',
      if (!full) 'شاشة الأذان',
      if (!battery) 'استثناء البطارية',
    ];
    setState(() {
      _missing = parts.isNotEmpty;
      _what = parts.join(' · ');
    });
    if (!_missing) return;
    // Once, on the first run that finds a grant missing: the app walks the
    // reader through it instead of waiting for him to find a settings screen.
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('grants_walked_through') ?? false) return;
    await prefs.setBool('grants_walked_through', true);
    if (!mounted) return;
    await Future<void>.delayed(const Duration(milliseconds: 900));
    // The exact-alarm grant is the one that decides whether the alarm is on
    // time at all, so the app asks the system for it before it shows the list.
    try {
      if (!await WakeGrants.exactAlarms()) await WakeGrants.requestExactAlarms();
    } catch (_) {}
    if (!mounted) return;
    try {
      await context.push('/grants');
    } catch (_) {}
    _read();
  }

  @override
  Widget build(BuildContext context) {
    if (!_missing) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: () async {
          await context.push('/grants');
          _read();
        },
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
          decoration: BoxDecoration(
            color: AppColors.cardDark,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.mutedGold.withOpacity(0.45)),
          ),
          child: Row(children: [
            Icon(Icons.notifications_off_outlined,
                size: 18, color: AppColors.mutedGold),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'الأذان ممكن يوصل متأخر أو ميجيش: ناقص $_what. اضغط علشان تظبطه.',
                textDirection: TextDirection.rtl,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 11.5,
                    height: 1.6,
                    color: AppColors.textPrimary),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
