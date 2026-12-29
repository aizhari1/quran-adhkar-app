import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/glass.dart';
import '../../../core/app_version.dart';

/// Where the text comes from and on what terms. This is a licence condition of
/// the tafsir and the Quran text, not a courtesy page.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('حول التطبيق')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: const [
          _Credit(
            title: 'النسخة',
            body: kAppBuildLabel,
          ),
          _Credit(
            title: 'نص القرآن',
            body:
                'نص المصحف داخل التطبيق بترتيب صفحات المصحف المدني. النص لا يُعدَّل ولا يُختصر.',
          ),
          _Credit(
            title: 'صور صفحات المصحف',
            body:
                'صور صفحات المصحف من النسخة الرقمية لمصحف المدينة النبوية — مجمع الملك فهد لطباعة المصحف الشريف، طبعة ١٤٤١هـ، بإذن المجمع للاستخدام الرقمي المجاني.',
          ),
          _Credit(
            title: 'التفسير الميسر',
            body:
                'التفسير الميسر — مجمع الملك فهد لطباعة المصحف الشريف، منشور كوقف مجاني للمسلمين يسمح بالنسخ وإعادة النشر، ويُعرض كما هو دون تغيير.',
          ),
          _Credit(
            title: 'تفسير ابن كثير',
            body:
                'يُحمَّل عند الطلب من واجهة محتوى Quran.com ويُحفظ على الجهاز للقراءة بدون نت بعد أول مرة.',
          ),
          _Credit(
            title: 'صور القراء',
            body:
                'صور الشيخ محمد رفعت والشيخ مصطفى إسماعيل من ويكيميديا كومنز، '
                'وكلتاهما ملك عام (Public domain)، ومقصوصتان لتصبحا مربعتين.',
            latin: 'Muhammad Rif\'at: '
                'https://commons.wikimedia.org/wiki/File:Muhammad_Rif%27at.jpg'
                '\nMustafa Ismail: '
                'https://commons.wikimedia.org/wiki/File:Mustafa_Ismail_(1).jpg'
                '\nBoth public domain, cropped to a square.',
          ),
          _Credit(
            title: 'تخريج الأحاديث',
            body: 'أحكام العلماء على الأحاديث من طبعة fawazahmed0/hadith-api '
                'الإنجليزية لنفس المصدر، بأرقام الأحاديث نفسها.',
            latin: 'Grading data: fawazahmed0/hadith-api '
                '(https://github.com/fawazahmed0/hadith-api), '
                'Abu Dawud, Tirmidhi, Nasa\'i, Ibn Majah.',
          ),
          _Credit(
            title: 'التلاوات',
            body:
                'تُبَثّ التلاوات من نفس المصدر ولا تُحفظ داخل التطبيق. الأصوات المصرية أولًا: عبد الباسط، المنشاوي، الحصري، الطبلاوي.',
          ),
          _Credit(
            title: 'صوت الذكر',
            body:
                'تسجيلات أذكار التذكير محفوظة داخل التطبيق وتشتغل بدون إنترنت، '
                'والنصوص من مجموعة «حصن المسلم».',
            // The licence line is kept verbatim and set as Latin text, so it
            // reads in its own direction instead of being wrapped by the
            // Arabic paragraph.
            latin: 'Recitation by Muhammad Jumah for OpenDua. OpenDua audio '
                'v0.0.3, licensed CC BY 4.0 - https://opendua.org/licence/audio'
                '\nCollection: Hisn al-Muslim.',
          ),
          _Credit(
            title: 'صوت الأذان',
            body:
                'أصوات الأذان محفوظة داخل التطبيق، وتشتغل بدون إنترنت: الحرم المكي، الحرم المدني، المسجد الأقصى، مشاري العفاسي، ناصر القطامي، عبدالباسط عبدالصمد، محمود خليل الحصري، وأذان الفجر لكل من مكة والمدينة والقاهرة. الأسماء كما تُعرف بها التسجيلات المنشورة.',
          ),
          _Credit(
            title: 'الخطوط',
            body:
                'IBM Plex Sans Arabic (SIL OFL 1.1)، Scheherazade New وAmiri (SIL OFL 1.1). وخط المصحف: KFGQPC Uthmanic Script HAFS — مجمع الملك فهد لطباعة المصحف الشريف، بإذن مجاني للاستخدام والنسخ والتوزيع دون تعديل، ونص الإذن محفوظ داخل التطبيق.',
          ),
          _Credit(
            title: 'المواقيت',
            body:
                'تُحسب على الجهاز من موقعك بإذنك، وبدون موقع تُحسب على القاهرة ويُذكر ذلك صراحة في الإعدادات.',
          ),
        ],
      ),
    );
  }
}

class _Credit extends StatelessWidget {
  const _Credit({required this.title, required this.body, this.latin});

  final String title;
  final String body;

  /// A credit that has to be shown in its own words and its own direction.
  final String? latin;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassSurface(
        radius: 20,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // A gold ring, not a star: no star anywhere in this app.
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.mutedGold, width: 1.4),
                  ),
                ),
                const SizedBox(width: 9),
                Text(title,
                    style: AppTypography.ui(AppTypography.labelSize,
                        weight: FontWeight.w600,
                        color: AppColors.textPrimary)),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              body,
              textDirection: TextDirection.rtl,
              style: AppTypography.ui(AppTypography.bodySize,
                  color: AppColors.textSecondary, height: 1.9),
            ),
            if (latin != null) ...[
              const SizedBox(height: 10),
              Text(
                latin!,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.left,
                style: AppTypography.ui(AppTypography.bodySize,
                    color: AppColors.textSecondary, height: 1.7),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
