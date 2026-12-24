import 'package:flutter/material.dart';

import '../../app/app_state.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../core/widgets/zad_widgets.dart';
import '../prayer/place_picker.dart';
import '../shell/home_shell.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pc = PageController();
  int _page = 0;
  static const _last = 7; // pages 0..7: 7 intro pages and one location step

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final app = context.app;
    await app.setOnboarded();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const HomeShell()),
    );
  }

  void _next() {
    if (_page >= _last) return;
    _pc.nextPage(
      duration: reducedMotion(context)
          ? Duration.zero
          : const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = <(IconData, String, String)>[
      (
        Icons.auto_awesome,
        context.tr('أهلًا بك في زاد', 'Welcome to ZAD'),
        context.tr(
          'رفيقك في يومك.. وذاكرتك للخير. مجاني بالكامل، بلا إعلانات ولا حسابات.',
          'Your daily companion and reminder of good. Completely free, no ads, no accounts.',
        ),
      ),
      (
        Icons.access_time_filled,
        context.tr('مواقيت الصلاة', 'Prayer times'),
        context.tr(
          'تُحسب على جهازك دون إنترنت، مع اختيار طريقة الحساب والمذهب في العصر.',
          'Calculated on your device without internet, with your choice of method and Asr rule.',
        ),
      ),
      (
        Icons.menu_book,
        context.tr('القرآن الكريم', 'The Quran'),
        context.tr(
          'مصحف كامل دون إنترنت، مع الفهرس والبحث والعلامات وورد يومي.',
          'The full Quran offline with navigation, search, bookmarks and a daily portion.',
        ),
      ),
      (
        Icons.wb_twilight,
        context.tr('الأذكار', 'Adhkar'),
        context.tr(
          'أذكار موثّقة المصدر مع عدّاد للتكرار.',
          'Adhkar with traceable sources and a repetition counter.',
        ),
      ),
      (
        Icons.nights_stay,
        context.tr('تذكير بالصيام', 'Fasting reminders'),
        context.tr(
          'الاثنين والخميس والأيام البيض وعرفة وعاشوراء وغيرها، دون تذكير في الأيام المنهيّ عن صيامها.',
          'Mondays, Thursdays, White Days, Arafah, Ashura and more, never on days when fasting is prohibited.',
        ),
      ),
      (
        Icons.calendar_month,
        context.tr('التقويم الهجري', 'Islamic calendar'),
        context.tr(
          'التواريخ الهجرية تقديرية ويمكنك تصحيحها بحسب بلدك.',
          'Hijri dates are estimates and you can correct them for your country.',
        ),
      ),
      (
        Icons.lock_outline,
        context.tr('خصوصيتك', 'Your privacy'),
        context.tr(
          'بياناتك تبقى على جهازك. لا حسابات ولا تتبّع، والموقع لا يُرسل إلى أي خادم.',
          'Your data stays on your device. No accounts, no tracking, location is never sent anywhere.',
        ),
      ),
    ];
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: _finish,
                child: Text(context.tr('تخطّي', 'Skip')),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pc,
                itemCount: _last + 1,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, i) {
                  if (i == _last) return _LocationStep(onDone: _finish);
                  final p = pages[i];
                  return Padding(
                    padding: const EdgeInsets.all(ZSpace.l),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        TweenAnimationBuilder<double>(
                          key: ValueKey(i),
                          tween: Tween(begin: 0.8, end: 1),
                          duration: reducedMotion(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 500),
                          curve: Curves.easeOutBack,
                          builder: (_, v, child) =>
                              Transform.scale(scale: v, child: child),
                          child: Container(
                            width: 140,
                            height: 140,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: cs.primaryContainer,
                              border: Border.all(color: ZColors.gold, width: 2),
                            ),
                            child: Icon(p.$1, size: 64, color: cs.primary),
                          ),
                        ),
                        const SizedBox(height: ZSpace.xl),
                        Text(
                          p.$2,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: ZSpace.m),
                        Text(
                          p.$3,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(
                                color: cs.onSurfaceVariant,
                                height: 1.7,
                              ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i <= _last; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.all(4),
                    width: i == _page ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _page
                          ? cs.primary
                          : cs.primary.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(ZSpace.m),
              child: _page >= _last
                  ? const SizedBox(height: 48)
                  : SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _next,
                        child: Text(context.tr('التالي', 'Next')),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Optional step: nothing is requested until the user taps a button.
class _LocationStep extends StatelessWidget {
  const _LocationStep({required this.onDone});
  final VoidCallback onDone;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(ZSpace.l),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.place_outlined,
            size: 64,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: ZSpace.l),
          Text(
            context.tr(
              'موقعك لمواقيت الصلاة',
              'Your location for prayer times',
            ),
            style: Theme.of(context).textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: ZSpace.m),
          Text(
            context.tr(
              'نطلب الموقع مرة واحدة فقط ولا نرسله لأي جهة. يمكنك بدلًا من ذلك اختيار مدينتك يدويًا، أو المتابعة وتحديدها لاحقًا.',
              'We ask for your location once and never send it anywhere. You can instead pick a city, or continue and set it later.',
            ),
            style: Theme.of(context).textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: ZSpace.l),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              icon: const Icon(Icons.my_location),
              label: Text(
                context.tr('استخدم موقعي الحالي', 'Use my current location'),
              ),
              onPressed: () async {
                final ok = await locateAndSave(context);
                if (ok && context.mounted) onDone();
              },
            ),
          ),
          const SizedBox(height: ZSpace.s),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.location_city),
              label: Text(context.tr('اختر مدينة', 'Choose a city')),
              onPressed: () async {
                final ok = await pickCity(context);
                if (ok && context.mounted) onDone();
              },
            ),
          ),
          TextButton(
            onPressed: onDone,
            child: Text(
              context.tr('ابدأ دون تحديد الموقع', 'Start without a location'),
            ),
          ),
        ],
      ),
    );
  }
}
