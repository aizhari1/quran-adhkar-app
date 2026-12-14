import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

/// The way out of a screen in ركن الأطفال.
///
/// The word, not only an arrow: a child who does not read the framework's back
/// arrow still reads «رجوع», and it sits where every other pushed screen in the
/// app keeps its back control.
class KidsBackButton extends StatelessWidget {
  const KidsBackButton({super.key});

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: () => Navigator.of(context).maybePop(),
        style: TextButton.styleFrom(
          foregroundColor: AppColors.textSecondary,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          minimumSize: const Size(0, 40),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Material mirrors the directional icons in this right-to-left
            // build, so arrow_back is the one that points the way out.
            const Icon(Icons.arrow_back, size: 17),
            const SizedBox(width: 4),
            Text(
              'رجوع',
              style: TextStyle(
                fontFamily: AppTypography.arabicUiFontFamily,
                fontSize: 13.5,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      );
}
