import 'package:flutter/material.dart';

import '../../../core/seasonal/season.dart';
import '../../../core/theme/app_colors.dart';

/// The one switch that turns seasonal theming off.
///
/// It names what it is currently doing rather than only being on or off, so a
/// reader can tell the difference between "off", "on but nothing is happening"
/// and "on and showing Ramadan" without opening anything else.
class SeasonalThemingTile extends StatelessWidget {
  const SeasonalThemingTile({
    super.key,
    required this.value,
    required this.onChanged,
    this.today,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  /// Injectable so the caption can be rendered for a chosen day.
  final DateTime? today;

  @override
  Widget build(BuildContext context) {
    final season = seasonFor(today ?? DateTime.now());
    final String caption;
    if (!value) {
      caption = 'مقفول — التطبيق بمظهره المعتاد';
    } else if (season == null) {
      caption = 'مفيش مناسبة دلوقتي — المظهر المعتاد شغال';
    } else {
      caption = 'شغّال دلوقتي: ${season.caption}';
    }
    return SwitchListTile(
      title: const Text('المظهر الموسمي'),
      subtitle: Text(caption),
      value: value,
      activeColor: AppColors.mutedGoldLight,
      onChanged: onChanged,
    );
  }
}
