import 'dart:async';

import 'package:flutter/material.dart';
import 'package:zad_core/zad_core.dart';

import '../../app/app_state.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../core/widgets/zad_widgets.dart';
import '../adhkar/adhkar_screen.dart';
import '../fasting/fasting_screen.dart';
import '../prayer/place_picker.dart';
import '../prayer/prayer_names.dart';
import '../quran/reader_screen.dart';
import '../shell/home_shell.dart';
import '../tasbeeh/tasbeeh_screen.dart';
import '../worship/worship_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final f = context.fmt;
    final now = app.nowAtPlace;
    final today = DateTime(now.year, now.month, now.day);
    final h = app.hijriOf(today);
    final fday = app.fasting.evaluate(today);
    final up = app.fasting
        .upcoming(today, days: 45)
        .where((d) => d.date.isAfter(today))
        .take(2)
        .toList();
    final cards = <Widget>[
      _DateCard(
        f: f,
        today: today,
        h: h,
        placeName: app.place?.name,
        onPlace: () => _choosePlace(context),
      ),
      _NextPrayerCard(app: app),
      _TodayCard(day: fday, f: f),
      if (up.isNotEmpty) _UpcomingFasts(days: up, f: f),
      _DailyAyah(app: app, today: today),
      _DailyDhikr(app: app, today: today),
      _ProgressRow(app: app, today: today),
      _QuickActions(),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.tr('زاد', 'ZAD'),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(ZSpace.m, 0, ZSpace.m, ZSpace.l),
        itemCount: cards.length,
        separatorBuilder: (_, _) => const SizedBox(height: ZSpace.m),
        itemBuilder: (_, i) => Reveal(index: i, child: cards[i]),
      ),
    );
  }

  Future<void> _choosePlace(BuildContext context) async {
    final gps = await showDialog<bool>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(ctx.tr('تحديد الموقع', 'Set location')),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              ctx.tr('استخدم موقعي الحالي', 'Use my current location'),
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.tr('اختر مدينة', 'Choose a city')),
          ),
        ],
      ),
    );
    if (gps == null || !context.mounted) return;
    gps ? await locateAndSave(context) : await pickCity(context);
  }
}

class _DateCard extends StatelessWidget {
  const _DateCard({
    required this.f,
    required this.today,
    required this.h,
    required this.placeName,
    required this.onPlace,
  });
  final Fmt f;
  final DateTime today;
  final HijriDate h;
  final String? placeName;
  final VoidCallback onPlace;
  @override
  Widget build(BuildContext context) {
    final adjusted = context.app.hijriAdjust != 0;
    return Container(
      padding: const EdgeInsets.all(ZSpace.m),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(ZRadius.card),
        gradient: const LinearGradient(
          colors: [ZColors.primary, ZColors.deepEmerald],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: IslamicPatternPainter(
                ZColors.gold.withValues(alpha: 0.08),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                f.hijri(h.year, h.month, h.day),
                style: const TextStyle(
                  color: ZColors.gold,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                adjusted
                    ? context.tr(
                        'هجري (مضبوط يدويًا)',
                        'Hijri (manually adjusted)',
                      )
                    : context.tr('هجري (تقديري)', 'Hijri (estimated)'),
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(height: ZSpace.s),
              Text(
                f.longDate(today),
                style: const TextStyle(color: Colors.white, fontSize: 16),
              ),
              const SizedBox(height: ZSpace.s),
              InkWell(
                onTap: onPlace,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.place_outlined,
                        size: 18,
                        color: Colors.white70,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        placeName ??
                            context.tr('حدّد موقعك', 'Set your location'),
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NextPrayerCard extends StatelessWidget {
  const _NextPrayerCard({required this.app});
  final AppState app;
  @override
  Widget build(BuildContext context) {
    final f = context.fmt;
    if (app.place == null) {
      return ZCard(
        child: EmptyState(
          icon: Icons.place_outlined,
          title: context.tr(
            'حدّد موقعك لعرض مواقيت الصلاة',
            'Set your location to see prayer times',
          ),
          message: context.tr(
            'تُحسب المواقيت على جهازك ولا يُرسل موقعك لأي جهة.',
            'Times are calculated on your device; your location is never sent.',
          ),
        ),
      );
    }
    final t = app.timesFor(
      DateTime(app.nowAtPlace.year, app.nowAtPlace.month, app.nowAtPlace.day),
    );
    if (t == null) {
      return ZCard(
        child: Text(
          context.tr(
            'تعذّر حساب المواقيت لهذا الموقع والتاريخ.',
            'Times cannot be calculated for this place and date.',
          ),
        ),
      );
    }
    final nowUtc = DateTime.now().toUtc();
    final next = t.next(nowUtc);
    String title;
    String count;
    if (next == null) {
      // After Isha: count down to tomorrow's Fajr.
      final n = app.nowAtPlace;
      final tm = app.timesFor(DateTime(n.year, n.month, n.day + 1));
      title = context.tr('الفجر', 'Fajr');
      count = tm == null ? '' : f.duration(tm.times.fajr.difference(nowUtc));
    } else {
      title = prayerName(context, next);
      count = f.duration(t.times.at(next).difference(nowUtc));
    }
    return ZCard(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('الصلاة القادمة', 'Next prayer'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Text(
                      title,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Text(
                  count,
                  key: ValueKey(count),
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: ZSpace.l),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final p in const [
                Prayer.fajr,
                Prayer.dhuhr,
                Prayer.asr,
                Prayer.maghrib,
                Prayer.isha,
              ])
                Column(
                  children: [
                    Text(
                      prayerName(context, p),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: p == next
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      f.time(t.local(p)),
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: p == next
                            ? Theme.of(context).colorScheme.primary
                            : null,
                        fontWeight: p == next
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: ZSpace.s),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              context.tr(
                'مواقيت محسوبة وليست إعلانًا رسميًا من مسجد.',
                'Calculated times, not an official mosque announcement.',
              ),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.day, required this.f});
  final FastingDay day;
  final Fmt f;
  @override
  Widget build(BuildContext context) {
    final msgs = <String>[];
    if (day.prohibition != null) {
      msgs.add(prohibitionText(context, day.prohibition!));
    }
    for (final o in day.occasions) {
      msgs.add(occasionTitle(context, o));
    }
    return ZCard(
      child: Row(
        children: [
          Icon(
            day.isProhibited ? Icons.block : Icons.nights_stay_outlined,
            color: day.isProhibited
                ? Theme.of(context).colorScheme.error
                : Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: ZSpace.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('اليوم', 'Today'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  msgs.isEmpty
                      ? context.tr(
                          'لا مناسبة صيام اليوم',
                          'No fasting occasion today',
                        )
                      : msgs.join(' • '),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UpcomingFasts extends StatelessWidget {
  const _UpcomingFasts({required this.days, required this.f});
  final List<FastingDay> days;
  final Fmt f;
  @override
  Widget build(BuildContext context) => ZCard(
    onTap: () => pushZ(context, const FastingScreen()),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr('أقرب أيام الصيام', 'Upcoming fasting days'),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: ZSpace.s),
        for (final d in days)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Text(
              '${f.weekday(d.date.weekday)} ${f.digits(d.date.day)}/${f.digits(d.date.month)} — ${d.occasions.map((o) => occasionTitle(context, o)).join('، ')}',
            ),
          ),
      ],
    ),
  );
}

class _DailyAyah extends StatelessWidget {
  const _DailyAyah({required this.app, required this.today});
  final AppState app;
  final DateTime today;
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<QuranData>(
      future: app.loadQuran(),
      builder: (context, snap) {
        if (snap.hasError) {
          return ZCard(
            child: Text(
              context.tr('تعذّر تحميل المصحف', 'Could not load the Quran'),
            ),
          );
        }
        final q = snap.data;
        if (q == null) {
          return const ZCard(
            child: SizedBox(height: 60, child: LoadingState()),
          );
        }
        // Deterministic pick: the same ayah all day, a different one each day.
        final idx =
            (today.difference(DateTime(2000)).inDays * 7919) % q.ayahCount;
        final r = q.refOf(idx);
        return ZCard(
          onTap: () => pushZ(
            context,
            ReaderScreen(initialPage: q.pageOf(r.surah, r.ayah)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('آية اليوم', 'Verse of the day'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: ZSpace.s),
              Text(
                q.ayahText(r.surah, r.ayah),
                textDirection: TextDirection.rtl,
                style: const TextStyle(
                  fontFamily: 'KFGQPCHafs',
                  fontSize: 24,
                  height: 2,
                ),
              ),
              const SizedBox(height: ZSpace.s),
              Text(
                '${q.surahs[r.surah - 1].nameAr} ﴿${context.fmt.digits(r.ayah)}﴾',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DailyDhikr extends StatelessWidget {
  const _DailyDhikr({required this.app, required this.today});
  final AppState app;
  final DateTime today;
  @override
  Widget build(BuildContext context) {
    final items = app.adhkar.items;
    if (items.isEmpty) return const SizedBox.shrink();
    final it = items[today.difference(DateTime(2000)).inDays % items.length];
    return ZCard(
      onTap: () => pushZ(context, const AdhkarScreen()),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('ذكر اليوم', 'Dhikr of the day'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: ZSpace.s),
          Text(
            it.arabic,
            textDirection: TextDirection.rtl,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 18,
              height: 1.9,
            ),
          ),
          const SizedBox(height: ZSpace.s),
          Text(
            it.sourceLabelAr,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressRow extends StatelessWidget {
  const _ProgressRow({required this.app, required this.today});
  final AppState app;
  final DateTime today;
  @override
  Widget build(BuildContext context) {
    final f = context.fmt;
    final goal = app.quranRepo.dailyGoalPages;
    final read = app.quranRepo.pagesReadOn(today);
    final habits = app.worshipRepo.habits();
    final done = app.worshipRepo
        .doneOn(today)
        .where((id) => habits.any((h) => h.id == id))
        .length;
    final w = habits.isEmpty ? 0.0 : done / habits.length;
    return Row(
      children: [
        Expanded(
          child: ZCard(
            onTap: () => pushZ(context, const WorshipScreen()),
            child: Column(
              children: [
                ProgressRing(
                  value: w,
                  label: '${f.digits((w * 100).round())}%',
                ),
                const SizedBox(height: ZSpace.s),
                Text(context.tr('عباداتي اليوم', 'My worship today')),
              ],
            ),
          ),
        ),
        const SizedBox(width: ZSpace.m),
        Expanded(
          child: ZCard(
            child: Column(
              children: [
                ProgressRing(
                  value: read / goal,
                  label: '${f.digits(read)}/${f.digits(goal)}',
                ),
                const SizedBox(height: ZSpace.s),
                Text(context.tr('ورد القرآن (صفحات)', 'Quran portion (pages)')),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickActions extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final shell = HomeShellState.of(context);
    Widget a(IconData i, String label, VoidCallback onTap) => Expanded(
      child: ZCard(
        padding: const EdgeInsets.symmetric(
          vertical: ZSpace.m,
          horizontal: ZSpace.xs,
        ),
        onTap: onTap,
        child: Column(
          children: [
            Icon(i, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 6),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
    return Row(
      children: [
        a(
          Icons.menu_book,
          context.tr('تابع القراءة', 'Continue reading'),
          () async {
            final app = context.app;
            final page = app.quranRepo.lastPage;
            await pushZ(context, ReaderScreen(initialPage: page));
          },
        ),
        const SizedBox(width: ZSpace.s),
        a(
          Icons.wb_twilight,
          context.tr('الأذكار', 'Adhkar'),
          () => pushZ(context, const AdhkarScreen()),
        ),
        const SizedBox(width: ZSpace.s),
        a(
          Icons.touch_app_outlined,
          context.tr('المسبحة', 'Tasbeeh'),
          () => pushZ(context, const TasbeehScreen()),
        ),
        const SizedBox(width: ZSpace.s),
        a(
          Icons.explore_outlined,
          context.tr('القبلة', 'Qibla'),
          () => shell?.goTo(1),
        ),
      ],
    );
  }
}
