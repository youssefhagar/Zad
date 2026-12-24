import 'package:flutter/material.dart';

import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../core/widgets/zad_widgets.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});
  @override
  Widget build(BuildContext context) {
    Widget block(String title, String body) => Padding(
      padding: const EdgeInsets.only(bottom: ZSpace.m),
      child: ZCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 6),
            Text(body),
          ],
        ),
      ),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('عن زاد والمصادر', 'About & sources')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(ZSpace.m),
        children: [
          Center(
            child: Text(
              'زاد • ZAD',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: ZColors.gold,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Center(
            child: Text(
              context.tr(
                'رفيقك في يومك.. وذاكرتك للخير',
                'Your daily companion and reminder of good',
              ),
            ),
          ),
          const SizedBox(height: ZSpace.m),
          block(
            context.tr('نبذة', 'About'),
            context.tr(
              'مشروع خيري مجاني، بلا إعلانات ولا اشتراكات ولا حسابات.',
              'A free charitable project: no ads, no subscriptions, no accounts.',
            ),
          ),
          block(
            context.tr('الخصوصية', 'Privacy'),
            context.tr(
              'بياناتك تُخزَّن على جهازك فقط. التطبيق لا يتصل بالإنترنت لأي وظيفة، ولا يُرسل موقعك. يُطلب الموقع مرة واحدة عند ضغطك زر تحديد الموقع فقط، وبدقة تقريبية. لا تحليلات ولا تتبع. (راجع docs/PRIVACY_POLICY.md.)',
              'Your data is stored on this device only. The app does not use the internet for any feature and never sends your location. Location is requested once, only when you tap the button, at approximate accuracy. No analytics or tracking. (See docs/PRIVACY_POLICY.md.)',
            ),
          ),
          block(
            context.tr('حالة المراجعة الشرعية', 'Religious review status'),
            context.tr(
              'لم تُراجَع المحتويات الدينية بعد من عالم مختص. تنتظر المراجعة: قواعد الصيام ونصوصها، تعليقات المناسبات، الأذكار ومصادرها. لا ندّعي درجات الأحاديث. (docs/RELIGIOUS_REVIEW_CHECKLIST.md)',
              'Religious content has NOT yet been reviewed by a qualified scholar. Awaiting review: fasting rules and their texts, occasion notes, adhkar and their sources. No hadith grades are asserted. (docs/RELIGIOUS_REVIEW_CHECKLIST.md)',
            ),
          ),
          block(
            context.tr('التاريخ الهجري', 'Hijri dates'),
            context.tr(
              'حساب جدولي تقديري. قد يخالف الرؤية الرسمية بيوم أو يومين، ويمكنك تصحيحه يدويًا.',
              'Calculated (tabular) estimates. They can differ from the official sighting by a day or two; you can correct them manually.',
            ),
          ),
          SectionTitle(context.tr('المصادر', 'Sources')),
          block(
            context.tr('نص القرآن', 'Quran text'),
            'quran-text 0.1.0 (KFGQPC Uthmanic Hafs v3.0, مجمع الملك فهد). Terms: licenses/quran-text-and-KFGQPC-terms.txt',
          ),
          block(
            context.tr('الأذكار', 'Adhkar'),
            'fawazahmed0/hadith-api (ara-bukhari, ara-muslim; Unlicense). ${context.tr('الأرقام بترقيم المصدر', 'Numbers follow the dataset')}.',
          ),
          block(
            context.tr('مواقيت الصلاة', 'Prayer times'),
            'Adhan (batoulapps/adhan-js, MIT), Jean Meeus – Astronomical Algorithms. ${context.tr('منقولة إلى Dart ومُقارَنة بالأصل.', 'Ported to Dart and compared against the original.')}',
          ),
          block(
            context.tr('الخط', 'Fonts'),
            'Cairo (SIL OFL 1.1), KFGQPC Uthmanic Hafs.',
          ),
          const SizedBox(height: ZSpace.s),
          OutlinedButton.icon(
            icon: const Icon(Icons.article_outlined),
            label: Text(
              context.tr('تراخيص المكتبات المفتوحة', 'Open-source licences'),
            ),
            onPressed: () => showLicensePage(
              context: context,
              applicationName: 'ZAD',
              applicationVersion: '0.1.0',
            ),
          ),
        ],
      ),
    );
  }
}
