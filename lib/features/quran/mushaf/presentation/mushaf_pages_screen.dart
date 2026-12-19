import 'package:flutter/material.dart';

import '../../../../core/format/arabic_numbers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/back_text_button.dart';

/// The printed Madinah page, as printed: 604 pages of the KFGQPC Madinah mushaf
/// rendered by Sakina (light set), shown one page at a time in the app's own
/// frame.
///
/// Page images rather than a per-page font: the font route needs a newer Flutter
/// than this project pins, and the images are the plate itself rather than
/// something imitating it. The cost is the APK size, and it is in the report.
class MushafPagesScreen extends StatefulWidget {
  const MushafPagesScreen({super.key, this.initialPage = 1});

  final int initialPage;

  @override
  State<MushafPagesScreen> createState() => _MushafPagesScreenState();
}

class _MushafPagesScreenState extends State<MushafPagesScreen> {
  static const int pageCount = 604;

  late final PageController _controller =
      PageController(initialPage: widget.initialPage - 1);
  late int _page = widget.initialPage;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.cream,
        appBar: AppBar(
          leading: const BackTextButton(),
          leadingWidth: 96,
          title: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text('المصحف · صفحة ${arabicDigits(_page)}'),
          ),
          centerTitle: true,
        ),
        body: Directionality(
          textDirection: TextDirection.rtl,
          child: PageView.builder(
            controller: _controller,
            // An Arabic book advances to the left, the way the print does.
            reverse: true,
            itemCount: pageCount,
            onPageChanged: (i) => setState(() => _page = i + 1),
            itemBuilder: (context, i) => _PageSheet(page: i + 1),
          ),
        ),
      );
}

/// One printed page in the app's frame: the gold hairline the app uses around
/// its cards, the page itself, and the footer the print carries.
class _PageSheet extends StatelessWidget {
  const _PageSheet({required this.page});
  final int page;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.mutedGold.withOpacity(0.45)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Expanded(
                child: Image.asset(
                  'assets/mushaf/p$page.png',
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                  errorBuilder: (context, error, stack) => Center(
                    child: Text('الصفحة $page مش موجودة',
                        style: TextStyle(
                            fontFamily: AppTypography.arabicUiFontFamily,
                            color: AppColors.textMuted)),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  'الصفحة ${arabicDigits(page)}',
                  style: TextStyle(
                      fontFamily: AppTypography.arabicUiFontFamily,
                      fontSize: 11,
                      color: AppColors.textMuted),
                ),
              ),
            ],
          ),
        ),
      );
}
