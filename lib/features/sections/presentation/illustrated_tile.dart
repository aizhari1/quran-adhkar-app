import 'package:flutter/material.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

/// A shortcut tile: the same flat card the rest of the app uses, an icon and a
/// name. A season changes the icon's colour and nothing else.
class IllustratedTile extends StatelessWidget {
  const IllustratedTile(
      {super.key,
      required this.title,
      required this.icon,
      required this.onTap});

  final String title;
  final AppIcon icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: AppColors.cardShadow,
        ),
        child: Material(
          color: AppColors.cardDark,
          clipBehavior: Clip.antiAlias,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.deepEmerald.withOpacity(0.12),
                    ),
                    child: Center(
                      child: AppIconView(icon,
                          size: 25,
                          color: AppColors.season?.accent ??
                              AppColors.deepEmerald),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontFamily: AppTypography.arabicUiFontFamily,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary)),
                ],
              ),
            ),
          ),
        ),
      );
}
