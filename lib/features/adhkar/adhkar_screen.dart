import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zad_core/zad_core.dart';

import '../../app/app_state.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../core/widgets/zad_widgets.dart';

String categoryName(BuildContext c, AdhkarCategory k) => switch (k) {
  AdhkarCategory.morning => c.tr('أذكار الصباح', 'Morning'),
  AdhkarCategory.evening => c.tr('أذكار المساء', 'Evening'),
  AdhkarCategory.afterPrayer => c.tr('بعد الصلاة', 'After prayer'),
  AdhkarCategory.sleeping => c.tr('عند النوم', 'Before sleep'),
  AdhkarCategory.waking => c.tr('عند الاستيقاظ', 'On waking'),
  AdhkarCategory.enteringHome => c.tr('دخول المنزل', 'Entering home'),
  AdhkarCategory.leavingHome => c.tr('الخروج من المنزل', 'Leaving home'),
  AdhkarCategory.quranic => c.tr('أدعية قرآنية', 'Quranic supplications'),
  AdhkarCategory.daily => c.tr('أدعية يومية', 'Daily duas'),
};

class AdhkarScreen extends StatelessWidget {
  const AdhkarScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final lib = app.adhkar;
    final favs = app.adhkarRepo.favorites();
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('الأذكار والأدعية', 'Adhkar & Duas')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(ZSpace.m),
        children: [
          ZCard(
            color: Theme.of(context).colorScheme.primaryContainer,
            child: Text(
              context.tr(
                'كل نص هنا مقتبس حرفيًا من مصدر مذكور (البخاري، مسلم، أو القرآن). لا ندّعي درجة الحديث، والمحتوى ينتظر مراجعة عالم قبل النشر العام. الأقسام الفارغة ستُملأ بعد التحقق من مصدرها.',
                'Every text is quoted verbatim from the cited source (Bukhari, Muslim or the Quran). ZAD asserts no hadith grading and content awaits scholar review before public release. Empty sections will be filled once their sources are verified.',
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          const SizedBox(height: ZSpace.m),
          ListTile(
            leading: const Icon(Icons.favorite_border),
            title: Text(context.tr('المفضلة', 'Favourites')),
            trailing: Text(context.fmt.digits(favs.length)),
            onTap: () => pushZ(
              context,
              _AdhkarList(
                title: context.tr('المفضلة', 'Favourites'),
                items: [
                  for (final i in lib.items)
                    if (favs.contains(i.id)) i,
                ],
              ),
            ),
          ),
          for (final c in AdhkarCategory.values)
            ListTile(
              leading: const Icon(Icons.wb_twilight),
              title: Text(categoryName(context, c)),
              trailing: Text(
                lib.inCategory(c).isEmpty
                    ? context.tr('قيد التحقق', 'pending')
                    : context.fmt.digits(lib.inCategory(c).length),
              ),
              onTap: () => pushZ(
                context,
                _AdhkarList(
                  title: categoryName(context, c),
                  items: lib.inCategory(c),
                ),
              ),
            ),
          const Divider(),
          _Reminders(),
        ],
      ),
    );
  }
}

class _Reminders extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final cfg = app.notifConfig;
    Widget row(NotifCategory c, String label, int fallback) {
      final on = cfg.enabled.contains(c);
      final m = cfg.minutesOf(c, fallback);
      return SwitchListTile(
        title: Text(label),
        subtitle: Text(context.fmt.time(DateTime(2000, 1, 1, m ~/ 60, m % 60))),
        value: on,
        onChanged: (v) async {
          if (v &&
              !await app.notifications.areEnabled() &&
              !await app.notifications.requestPermission()) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    context.tr(
                      'إذن الإشعارات غير ممنوح.',
                      'Notification permission not granted.',
                    ),
                  ),
                ),
              );
            }
            return;
          }
          if (v && context.mounted) {
            final t = await showTimePicker(
              context: context,
              initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60),
            );
            if (t != null) await app.setNotifMinutes(c, t.hour * 60 + t.minute);
          }
          await app.setNotifEnabled(c, v);
        },
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr('تذكيرات', 'Reminders'),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        row(
          NotifCategory.adhkarMorning,
          context.tr('أذكار الصباح', 'Morning adhkar'),
          6 * 60,
        ),
        row(
          NotifCategory.adhkarEvening,
          context.tr('أذكار المساء', 'Evening adhkar'),
          17 * 60,
        ),
      ],
    );
  }
}

class _AdhkarList extends StatelessWidget {
  const _AdhkarList({required this.title, required this.items});
  final String title;
  final List<AdhkarItem> items;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: items.isEmpty
        ? EmptyState(
            icon: Icons.hourglass_empty,
            title: context.tr(
              'لا محتوى موثّقًا بعد',
              'No verified content yet',
            ),
            message: context.tr(
              'لا نعرض نصًا لم نتحقق من مصدره.',
              'We do not show text whose source we have not verified.',
            ),
          )
        : ListView.separated(
            padding: const EdgeInsets.all(ZSpace.m),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: ZSpace.m),
            itemBuilder: (_, i) => Reveal(
              index: i,
              child: _AdhkarCard(item: items[i]),
            ),
          ),
  );
}

class _AdhkarCard extends StatefulWidget {
  const _AdhkarCard({required this.item});
  final AdhkarItem item;
  @override
  State<_AdhkarCard> createState() => _AdhkarCardState();
}

class _AdhkarCardState extends State<_AdhkarCard> {
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final it = widget.item;
    final n = app.nowAtPlace;
    final day = DateTime(n.year, n.month, n.day);
    final done = app.adhkarRepo.done(it.id, day);
    final fav = app.adhkarRepo.favorites().contains(it.id);
    final complete = done >= it.count;
    final isQuran = it.sourceKind == 'quran';
    return ZCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  it.titleAr,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              IconButton(
                tooltip: fav
                    ? context.tr('إزالة من المفضلة', 'Remove favourite')
                    : context.tr('إضافة للمفضلة', 'Add favourite'),
                icon: Icon(fav ? Icons.favorite : Icons.favorite_border),
                onPressed: () async {
                  await app.adhkarRepo.toggleFavorite(it.id);
                  setState(() {});
                },
              ),
              IconButton(
                tooltip: context.tr('نسخ', 'Copy'),
                icon: const Icon(Icons.copy),
                onPressed: () => Clipboard.setData(
                  ClipboardData(text: '${it.arabic}\n— ${it.sourceLabelAr}'),
                ),
              ),
            ],
          ),
          Text(
            it.arabic,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: isQuran ? 'KFGQPCHafs' : 'Cairo',
              fontSize: isQuran ? 24 : 20,
              height: 2,
            ),
          ),
          const SizedBox(height: ZSpace.s),
          Text(it.sourceLabelAr, style: Theme.of(context).textTheme.bodySmall),
          Text(
            isQuran
                ? context.tr(
                    'آية كاملة من المصحف.',
                    'A whole ayah from the Quran.',
                  )
                : context.tr(
                    'درجة الحديث: لا ندّعي درجة (قيد المراجعة).',
                    'Hadith grade: none asserted (pending review).',
                  ),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          if (!isQuran && it.count == 1)
            Text(
              context.tr(
                'عدد التكرار غير محدد في هذا النص.',
                'No repetition count is specified in this text.',
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          const SizedBox(height: ZSpace.s),
          Row(
            children: [
              Expanded(
                child: LinearProgressIndicator(
                  value: done / it.count,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: ZSpace.m),
              FilledButton.tonal(
                onPressed: complete
                    ? null
                    : () async {
                        HapticFeedback.selectionClick();
                        await app.adhkarRepo.increment(it.id, it.count, day);
                        setState(() {});
                      },
                child: Text(
                  complete
                      ? context.tr('تم', 'Done')
                      : '${context.fmt.digits(done)}/${context.fmt.digits(it.count)}',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
