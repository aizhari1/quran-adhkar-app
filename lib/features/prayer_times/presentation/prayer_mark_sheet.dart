import 'package:flutter/material.dart';

import '../../../core/format/arabic_numbers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_typography.dart';

/// Editing one prayer's record.
///
/// Tapping a prayer that is already marked used to take the mark away, so
/// correcting a mistake meant removing the record and putting it back. This
/// sheet edits it in place: the record keeps its place, and the user chooses what it
/// should say. Returns true for prayed, false for not prayed, null if the user just
/// closes it.
Future<bool?> showPrayerMarkSheet(
  BuildContext context, {
  required String name,
  required DateTime time,
  required bool prayed,
  String? timeZone,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (context) {
      final ink = AppColors.textPrimary;
      return SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
          decoration: BoxDecoration(
            color: AppColors.isDark ? const Color(0xFF1A211A) : const Color(0xFFFBF9F1),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.glassBorder),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 28,
                  offset: Offset(0, 14)),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                      color: AppColors.glassBorder,
                      borderRadius: BorderRadius.circular(2)),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      name,
                      style: TextStyle(
                          fontFamily: AppTypography.classicArabic,
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          height: 1.4,
                          color: ink),
                    ),
                  ),
                  Text(
                    formatTimeArabic(time, timeZone: timeZone),
                    style: TextStyle(
                        fontFamily: AppTypography.arabicUiFontFamily,
                        fontSize: 13,
                        color: AppColors.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                prayed ? 'مسجّلة إنك صلّيتها' : 'مش مسجّلة',
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 12.5,
                    color: prayed ? AppColors.mutedGold : AppColors.textMuted),
              ),
              const SizedBox(height: 16),
              // The record is edited where it stands: the two states are both
              // one tap away, and nothing has to be removed first.
              Row(
                children: [
                  Expanded(
                    child: _Choice(
                      label: 'صلّيتها',
                      icon: AppIcon.check,
                      filled: true,
                      selected: prayed,
                      onTap: () => Navigator.of(context).pop(true),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _Choice(
                      label: 'مش صلّيتها',
                      icon: AppIcon.reset,
                      filled: false,
                      selected: !prayed,
                      onTap: () => Navigator.of(context).pop(false),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text('قفل',
                      style: TextStyle(
                          fontFamily: AppTypography.arabicUiFontFamily,
                          fontSize: 13,
                          color: AppColors.textSecondary)),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.icon,
    required this.filled,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final AppIcon icon;
  final bool filled;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final surface = filled
        ? (selected ? const Color(0xFF22351F) : const Color(0xFF2F4430))
        : (AppColors.isDark
            ? const Color(0x1AF7F4EC)
            : const Color(0x0F23261E));
    final ink = filled
        ? const Color(0xFFF8FAF0)
        : (selected ? AppColors.textPrimary : AppColors.textSecondary);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 54,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: filled
                  ? (selected ? AppColors.mutedGold : Colors.transparent)
                  : AppColors.glassBorder),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppIconView(icon, size: 18, color: ink),
            const SizedBox(width: 8),
            Text(label,
                style: TextStyle(
                    fontFamily: AppTypography.arabicUiFontFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: ink)),
          ],
        ),
      ),
    );
  }
}
