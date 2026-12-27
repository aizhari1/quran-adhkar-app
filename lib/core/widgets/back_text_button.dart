import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// The way out of a screen.
///
/// The word, not only an arrow: a child who does not read the framework's back
/// arrow still reads «رجوع», and it sits where every other pushed screen in the
/// app keeps its back control.
class BackTextButton extends StatelessWidget {
  const BackTextButton({super.key});

  @override
  Widget build(BuildContext context) {
    // The colour of whatever it sits on: cream in the green head, ink on paper.
    final ink = IconTheme.of(context).color ?? AppColors.textSecondary;
    return TextButton(
        // Inside the app's own history this pops; a screen that was opened
        // from the tab bar has nothing behind it, so it goes home instead of
        // doing nothing.
        onPressed: () {
          final router = GoRouter.of(context);
          if (router.canPop()) {
            router.pop();
          } else {
            router.go('/home');
          }
        },
        style: TextButton.styleFrom(
          foregroundColor: ink,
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
                color: ink,
              ),
            ),
          ],
        ),
      );
  }
}
