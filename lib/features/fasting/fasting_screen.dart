import 'package:flutter/material.dart';
import 'package:zad_core/zad_core.dart';

import '../../app/app_state.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../core/widgets/zad_widgets.dart';
import '../prayer/prayer_names.dart';

String occasionExplain(BuildContext c, FastingOccasion o) => switch (o) {
  FastingOccasion.ramadan => c.tr(
    'صيام رمضان فريضة. تتبّع قضاء ما فاتك من تبويب «صيامي».',
    'Ramadan fasting is obligatory. Track make-up days in “My fasting”.',
  ),
  FastingOccasion.monday || FastingOccasion.thursday => c.tr(
    'من الصيام التطوعي الأسبوعي المعروف. المصدر النصي ينتظر مراجعة عالم.',
    'A well-known weekly voluntary fast. Textual source awaiting scholar review.',
  ),
  FastingOccasion.whiteDay => c.tr(
    'الأيام ١٣ و١٤ و١٥ من كل شهر هجري. لا يُعدّ ١٣ ذو الحجة منها لأنه من أيام التشريق.',
    '13th–15th of each Hijri month. 13 Dhul Hijjah is excluded as it is a day of Tashreeq.',
  ),
  FastingOccasion.chosenMonthlyDay => c.tr(
    'يوم اخترتَه ضمن صيام ثلاثة أيام من كل شهر.',
    'A day you chose for “three days a month”.',
  ),
  FastingOccasion.alternateDay => c.tr(
    'جدول شخصي لصيام يوم وإفطار يوم، تحدده أنت. هذا تنظيم شخصي وليس حكمًا.',
    'Your own alternate-day schedule. Personal planning, not a ruling.',
  ),
  FastingOccasion.arafah => c.tr(
    'يوم التاسع من ذي الحجة لغير الحاج. لا يُستحب للحاج الواقف بعرفة صيامه.',
    '9 Dhul Hijjah, for non-pilgrims. Not recommended for the pilgrim standing at Arafah.',
  ),
  FastingOccasion.tasua || FastingOccasion.ashura => c.tr(
    '٩ و١٠ محرم. يُقرن بينهما أو يُصام عاشوراء مع يوم قبله أو بعده بحسب اختلاف أهل العلم.',
    '9 and 10 Muharram. Scholars differ on whether to pair Ashura with a day before or after.',
  ),
  FastingOccasion.dhulHijjahFirstNine => c.tr(
    'الأيام التسعة الأولى من ذي الحجة، دون يوم العيد.',
    'First nine days of Dhul Hijjah, excluding Eid day.',
  ),
  FastingOccasion.shawwalSix => c.tr(
    'ست من شوال بعد عيد الفطر. يتوقف التذكير عند إكمالها في سجلك.',
    'Six days of Shawwal after Eid. Reminders stop once you record six.',
  ),
  FastingOccasion.shaban => c.tr(
    'التطوع في شعبان. اختلف العلماء في الصيام بعد منتصفه لمن لا عادة له.',
    'Voluntary fasting in Sha\'ban. Scholars differ about fasting after mid-month for someone without a habit.',
  ),
};

class FastingScreen extends StatelessWidget {
  const FastingScreen({super.key});
  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 3,
    child: Scaffold(
      appBar: AppBar(
        title: Text(context.tr('الصيام', 'Fasting')),
        bottom: TabBar(
          tabs: [
            Tab(text: context.tr('التقويم', 'Calendar')),
            Tab(text: context.tr('التذكيرات', 'Reminders')),
            Tab(text: context.tr('صيامي', 'My fasting')),
          ],
        ),
      ),
      body: const TabBarView(
        children: [_CalendarTab(), _RemindersTab(), _MyFastingTab()],
      ),
    ),
  );
}

class _CalendarTab extends StatelessWidget {
  const _CalendarTab();
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final f = context.fmt;
    final now = app.nowAtPlace;
    final today = DateTime(now.year, now.month, now.day);
    final days = app.fasting.upcoming(today, days: 120);
    return ListView(
      padding: const EdgeInsets.all(ZSpace.m),
      children: [
        const EstimateNote(),
        const SizedBox(height: ZSpace.m),
        if (days.isEmpty)
          EmptyState(
            icon: Icons.event_busy,
            title: context.tr('لا أيام قادمة', 'No upcoming days'),
            message: context.tr(
              'فعّل أنواع الصيام من تبويب التذكيرات.',
              'Enable fasting types in the Reminders tab.',
            ),
          ),
        for (var i = 0; i < days.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: ZSpace.s),
            child: Reveal(
              index: i < 6 ? i : 0,
              child: ZCard(
                child: Theme(
                  data: Theme.of(
                    context,
                  ).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: EdgeInsets.zero,
                    title: Text(
                      days[i].occasions
                          .map((o) => occasionTitle(context, o))
                          .join('، '),
                    ),
                    subtitle: Text(
                      '${f.weekday(days[i].date.weekday)} ${f.gregorian(days[i].date)} • ${f.hijri(days[i].hijri.year, days[i].hijri.month, days[i].hijri.day)}',
                    ),
                    children: [
                      for (final o in days[i].occasions)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(occasionExplain(context, o)),
                          ),
                        ),
                      if (days[i].notes.contains(
                        FastingNote.arafahNotForPilgrim,
                      ))
                        Text(
                          context.tr(
                            'ملاحظة: للحاج حكم مختلف.',
                            'Note: pilgrims have a different ruling.',
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        Text(
          context.tr(
            'المراجع الشرعية لكل مناسبة تنتظر مراجعة عالم قبل النشر. راجع «عن زاد والمصادر».',
            'Religious references for each occasion await scholar review before release. See “About & sources”.',
          ),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _RemindersTab extends StatelessWidget {
  const _RemindersTab();
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = app.fastingPrefs;
    final cfg = app.notifConfig;
    Widget sw(String ar, String en, String key, bool v) => SwitchListTile(
      title: Text(context.tr(ar, en)),
      value: v,
      onChanged: (x) => app.setFastFlag(key, x),
    );
    return ListView(
      padding: const EdgeInsets.all(ZSpace.m),
      children: [
        sw('الاثنين', 'Mondays', 'f.mon', p.mondays),
        sw('الخميس', 'Thursdays', 'f.thu', p.thursdays),
        sw(
          'الأيام البيض (١٣–١٥)',
          'White Days (13–15)',
          'f.white',
          p.whiteDays,
        ),
        sw(
          'التسعة الأولى من ذي الحجة',
          'First nine of Dhul Hijjah',
          'f.dhul9',
          p.dhulHijjahFirstNine,
        ),
        sw('ست من شوال', 'Six of Shawwal', 'f.shawwal', p.shawwalSix),
        sw('شعبان', "Sha'ban", 'f.shaban', p.shaban),
        ListTile(
          title: Text(
            context.tr(
              'ثلاثة أيام من كل شهر (أيام تختارها)',
              'Three days a month (your choice)',
            ),
          ),
          subtitle: Text(
            p.chosenMonthlyDays.isEmpty
                ? context.tr('لم تختر', 'None chosen')
                : (p.chosenMonthlyDays.toList()..sort())
                      .map(context.fmt.digits)
                      .join('، '),
          ),
          onTap: () async {
            final r = await showDialog<Set<int>>(
              context: context,
              builder: (_) => _DayPicker(initial: p.chosenMonthlyDays),
            );
            if (r != null) await app.setChosenDays(r);
          },
        ),
        SwitchListTile(
          title: Text(
            context.tr(
              'صيام داود (يوم وفطر يوم)',
              "Dawud's fast (alternate days)",
            ),
          ),
          subtitle: Text(
            p.alternateDayStart == null
                ? context.tr(
                    'يبدأ من اليوم عند التفعيل',
                    'Starts today when enabled',
                  )
                : context.fmt.gregorian(p.alternateDayStart!),
          ),
          value: p.alternateDayStart != null,
          onChanged: (v) => app.setAlternateStart(
            v
                ? DateTime(
                    app.nowAtPlace.year,
                    app.nowAtPlace.month,
                    app.nowAtPlace.day,
                  )
                : null,
          ),
        ),
        const Divider(),
        Text(
          context.tr('الإشعارات', 'Notifications'),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        SwitchListTile(
          title: Text(
            context.tr(
              'تذكير في مساء اليوم السابق',
              'Reminder the evening before',
            ),
          ),
          subtitle: Text(
            context.tr(
              'لا يُرسل أبدًا قبل يوم العيد أو أيام التشريق',
              'Never sent before Eid or the days of Tashreeq',
            ),
          ),
          value: cfg.enabled.contains(NotifCategory.fasting),
          onChanged: (v) => _enable(context, NotifCategory.fasting, v),
        ),
        SwitchListTile(
          title: Text(context.tr('السحور', 'Suhoor')),
          subtitle: Text(
            context.tr(
              'قبل الفجر المحسوب بـ ${context.fmt.digits(cfg.suhoorMinutesBeforeFajr)} دقيقة، في أيام الصيام فقط',
              '${context.fmt.digits(cfg.suhoorMinutesBeforeFajr)} min before calculated Fajr, on fasting days only',
            ),
          ),
          value: cfg.enabled.contains(NotifCategory.suhoor),
          onChanged: (v) => _enable(context, NotifCategory.suhoor, v),
        ),
        SwitchListTile(
          title: Text(context.tr('الإفطار', 'Iftar')),
          subtitle: Text(
            context.tr(
              'عند المغرب المحسوب، وليس إعلانًا رسميًا',
              'At calculated Maghrib, not an official announcement',
            ),
          ),
          value: cfg.enabled.contains(NotifCategory.iftar),
          onChanged: (v) => _enable(context, NotifCategory.iftar, v),
        ),
        if (app.place == null)
          Text(
            context.tr(
              'السحور والإفطار يحتاجان تحديد الموقع.',
              'Suhoor and iftar need a location.',
            ),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
      ],
    );
  }
}

Future<void> _enable(BuildContext context, NotifCategory c, bool on) async {
  final app = context.app;
  if (on && !await app.notifications.areEnabled()) {
    final ok = await app.notifications.requestPermission();
    if (!ok) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.tr(
                'إذن الإشعارات غير ممنوح. فعّله من إعدادات النظام.',
                'Notification permission not granted. Enable it in system settings.',
              ),
            ),
          ),
        );
      }
      return;
    }
  }
  await app.setNotifEnabled(c, on);
}

class _DayPicker extends StatefulWidget {
  const _DayPicker({required this.initial});
  final Set<int> initial;
  @override
  State<_DayPicker> createState() => _DayPickerState();
}

class _DayPickerState extends State<_DayPicker> {
  late final Set<int> _s = {...widget.initial};
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      context.tr('اختر أيامًا من الشهر الهجري', 'Pick days of the Hijri month'),
    ),
    content: SizedBox(
      width: 300,
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (var d = 1; d <= 30; d++)
            FilterChip(
              label: Text(context.fmt.digits(d)),
              selected: _s.contains(d),
              onSelected: (v) => setState(() => v ? _s.add(d) : _s.remove(d)),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.tr('إلغاء', 'Cancel')),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _s),
        child: Text(context.tr('حفظ', 'Save')),
      ),
    ],
  );
}

class _MyFastingTab extends StatelessWidget {
  const _MyFastingTab();
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final repo = app.fastingRepo;
    final f = context.fmt;
    final n = app.nowAtPlace;
    final today = DateTime(n.year, n.month, n.day);
    final kind = repo.kindOn(today);
    final entries = repo.records().entries.toList()
      ..sort((a, b) => b.key.compareTo(a.key));
    return ListView(
      padding: const EdgeInsets.all(ZSpace.m),
      children: [
        ZCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('هل صمتَ اليوم؟', 'Did you fast today?'),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: ZSpace.s),
              Wrap(
                spacing: 8,
                children: [
                  for (final k in FastKind.values)
                    ChoiceChip(
                      label: Text(switch (k) {
                        FastKind.voluntary => context.tr('تطوع', 'Voluntary'),
                        FastKind.ramadan => context.tr('رمضان', 'Ramadan'),
                        FastKind.makeup => context.tr('قضاء', 'Make-up'),
                      }),
                      selected: kind == k,
                      onSelected: (v) async {
                        await repo.setFast(today, v ? k : null);
                        await app.fastingRecordChanged();
                      },
                    ),
                ],
              ),
              if (app.fasting.evaluate(today).isProhibited)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    prohibitionText(
                      context,
                      app.fasting.evaluate(today).prohibition!,
                    ),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: ZSpace.m),
        ZCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('قضاء رمضان', 'Ramadan make-up'),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr(
                        'أيام فاتتني: ${f.digits(repo.missedRamadan)}',
                        'Days missed: ${f.digits(repo.missedRamadan)}',
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: '−',
                    onPressed: () async {
                      await repo.setMissed(repo.missedRamadan - 1);
                      app.changed();
                    },
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  IconButton(
                    tooltip: '+',
                    onPressed: () async {
                      await repo.setMissed(repo.missedRamadan + 1);
                      app.changed();
                    },
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
              Text(
                context.tr(
                  'قضيتُ: ${f.digits(repo.makeupDone)} • المتبقي: ${f.digits(repo.makeupRemaining)}',
                  'Made up: ${f.digits(repo.makeupDone)} • Remaining: ${f.digits(repo.makeupRemaining)}',
                ),
              ),
              const SizedBox(height: 4),
              Text(
                context.tr(
                  'هذا تتبّع شخصي وليس فتوى. اسأل أهل العلم في حالتك.',
                  'This is personal tracking, not a ruling. Ask a scholar about your situation.',
                ),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: ZSpace.m),
        ZCard(
          child: Row(
            children: [
              Expanded(
                child: Text(
                  context.tr(
                    'هدفي الأسبوعي (أيام تطوع)',
                    'Weekly goal (voluntary days)',
                  ),
                ),
              ),
              IconButton(
                tooltip: '−',
                onPressed: () async {
                  await repo.setWeeklyGoal(repo.weeklyGoal - 1);
                  app.changed();
                },
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text(f.digits(repo.weeklyGoal)),
              IconButton(
                tooltip: '+',
                onPressed: () async {
                  await repo.setWeeklyGoal(repo.weeklyGoal + 1);
                  app.changed();
                },
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
        ),
        SectionTitle(context.tr('سجلي', 'History')),
        if (entries.isEmpty)
          Padding(
            padding: const EdgeInsets.all(ZSpace.l),
            child: Center(
              child: Text(context.tr('لا سجلات بعد', 'No records yet')),
            ),
          ),
        for (final e in entries.take(60))
          ListTile(
            dense: true,
            title: Text(f.gregorian(DateTime.parse(e.key))),
            trailing: Text(switch (FastKind.values.byName(e.value)) {
              FastKind.voluntary => context.tr('تطوع', 'Voluntary'),
              FastKind.ramadan => context.tr('رمضان', 'Ramadan'),
              FastKind.makeup => context.tr('قضاء', 'Make-up'),
            }),
          ),
      ],
    );
  }
}
