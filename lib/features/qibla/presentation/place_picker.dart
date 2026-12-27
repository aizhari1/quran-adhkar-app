import 'package:flutter/material.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../data/places_eg.dart';

/// The place picker: every governorate of Egypt with its towns, searchable by
/// town or by governorate, all from the bundled list so it works offline.
class QiblaPlacePicker extends StatefulWidget {
  const QiblaPlacePicker({super.key, this.current});

  /// The place the screen is showing now, ticked in the list.
  final String? current;

  static Future<QiblaPlace?> show(BuildContext context, {String? current}) {
    return showModalBottomSheet<QiblaPlace>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.cardDark,
      builder: (_) => QiblaPlacePicker(current: current),
    );
  }

  @override
  State<QiblaPlacePicker> createState() => _QiblaPlacePickerState();
}

class _QiblaPlacePickerState extends State<QiblaPlacePicker> {
  final _controller = TextEditingController();
  List<QiblaPlace> _results = egyptPlaces;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _search(String value) {
    setState(() => _results = searchPlaces(value));
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height * 0.82;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SizedBox(
        height: height,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _controller,
                onChanged: _search,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'دوّر على المحافظة أو المدينة',
                  prefixIcon: const Center(widthFactor: 1, heightFactor: 1, child: AppIconView(AppIcon.search, size: 20)),
                  isDense: true,
                  filled: true,
                  fillColor: AppColors.glassFill,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Expanded(
              child: _results.isEmpty
                  ? Center(
                      child: Text(
                        'مفيش مكان بالاسم ده. جرّب اسم المحافظة.',
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    )
                  : ListView.builder(
                      itemCount: _results.length,
                      itemBuilder: (_, index) {
                        final place = _results[index];
                        final previous = index == 0 ? null : _results[index - 1];
                        final newGovernorate =
                            previous == null || previous.governorate != place.governorate;
                        final selected = place.name == widget.current;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (newGovernorate)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                                child: Text(
                                  place.governorate,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.mutedGold,
                                  ),
                                ),
                              ),
                            ListTile(
                              dense: true,
                              title: Text(place.name),
                              subtitle: place.capital
                                  ? Text('عاصمة المحافظة',
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textMuted))
                                  : null,
                              trailing: selected
                                  ? Icon(Icons.check,
                                      size: 18, color: AppColors.deepEmerald)
                                  : null,
                              onTap: () => Navigator.pop(context, place),
                            ),
                          ],
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
