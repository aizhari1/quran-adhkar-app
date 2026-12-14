import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

/// The overlay at real size, over a home screen, drawn from the same values the
/// Android service uses: scrim, centred panel, ayah, reference, two actions.
/// Two variants: the ayah at unlock, and the adhan card.
class OverlayPreviewScreen extends StatelessWidget {
  const OverlayPreviewScreen({super.key, this.adhan = false});

  final bool adhan;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          const _HomeBackdrop(),
          Container(color: const Color(0x66000000)),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Container(
                padding: const EdgeInsets.fromLTRB(24, 26, 24, 20),
                decoration: BoxDecoration(
                  color: const Color(0xF20E120F),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: const Color(0x66C5A46D)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      adhan ? 'حان وقت أذكار الصباح' : 'فَاذْكُرُونِي أَذْكُرْكُمْ',
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontFamily:
                            adhan ? 'IBMPlexSansArabic' : 'ScheherazadeNew',
                        fontSize: adhan ? 22 : 26,
                        height: 1.7,
                        fontWeight: adhan ? FontWeight.w600 : FontWeight.normal,
                        color: const Color(0xFFEFEBE0),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      adhan ? 'افتح التطبيق وكمّل بالترتيب' : 'سورة البقرة • ١٥٢',
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(
                        fontFamily: 'IBMPlexSansArabic',
                        fontSize: 13,
                        color: Color(0xFFD9B569),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _Action(
                          label: adhan ? 'افتح الأذكار' : 'آية تانية',
                          filled: true,
                        ),
                        const SizedBox(width: 10),
                        const _Action(label: 'بعدين', filled: false),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.label, required this.filled});

  final String label;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
      decoration: BoxDecoration(
        color: filled ? const Color(0xFF4E6B3F) : Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        border: filled ? null : Border.all(color: const Color(0x66C5A46D)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontFamily: 'IBMPlexSansArabic',
          fontSize: 15,
          color: Color(0xFFEFEBE0),
        ),
      ),
    );
  }
}

/// A stand-in home screen, so the overlay is seen where it actually lands.
class _HomeBackdrop extends StatelessWidget {
  const _HomeBackdrop();

  @override
  Widget build(BuildContext context) {
    const icons = [
      'الأذكار', 'القرآن', 'الصلاة', 'التسبيح',
      'الورد', 'الختمة', 'الإعدادات', 'الساعة',
    ];
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF41543F), Color(0xFF22301F)],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(26, 30, 26, 24),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Row(
                  children: [
                    Text('١:٣٩',
                        style: AppTypography.ui(AppTypography.labelSize,
                            color: Colors.white70)),
                    const Spacer(),
                    Icon(Icons.signal_cellular_alt,
                        size: 14, color: Colors.white54),
                    const SizedBox(width: 6),
                    Icon(Icons.wifi, size: 14, color: Colors.white54),
                    const SizedBox(width: 6),
                    Icon(Icons.battery_full, size: 14, color: Colors.white54),
                  ],
                ),
              ),
              Wrap(
                spacing: 22,
                runSpacing: 26,
                children: [
                  for (final name in icons)
                    Column(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: const Color(0x33F7F4EC),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                                color: AppColors.mutedGold.withOpacity(0.45)),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(name,
                            style: AppTypography.ui(AppTypography.captionSize,
                                color: Colors.white70)),
                      ],
                    ),
                ],
              ),
              const Spacer(),
              Container(
                height: 74,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.07),
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
