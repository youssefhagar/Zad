import 'package:flutter/material.dart';
import 'package:zad_core/zad_core.dart';

import '../../app/app_state.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../core/widgets/zad_widgets.dart';
import '../fasting/fasting_screen.dart';
import '../prayer/prayer_names.dart';

/// Named Islamic dates by Hijri month/day (calculated, not announced).
(String, String, String, String)? islamicEvent(HijriDate h) {
  if (h.month == 1 && h.day == 1) {
    return (
      'رأس السنة الهجرية',
      'Islamic New Year',
      'بداية السنة الهجرية.',
      'First day of the Hijri year.',
    );
  }
  if (h.month == 1 && h.day == 9) {
    return ('تاسوعاء', "Tasu'a", 'التاسع من محرم.', '9 Muharram.');
  }
  if (h.month == 1 && h.day == 10) {
    return ('عاشوراء', 'Ashura', 'العاشر من محرم.', '10 Muharram.');
  }
  if (h.month == 3 && h.day == 12) {
    return (
      '١٢ ربيع الأول',
      '12 Rabi al-awwal',
      'تاريخ يُحيي به بعض الناس ذكرى المولد؛ وفي الاحتفال به خلاف بين العلماء.',
      'Date some mark as the Prophet\'s birthday; scholars differ about commemorating it.',
    );
  }
  if (h.month == 9 && h.day == 1) {
    return (
      'أول رمضان',
      'First of Ramadan',
      'بداية الصيام الواجب، ويثبت بالرؤية أو إكمال العدة.',
      'Obligatory fasting begins; established by sighting or completing 30 days.',
    );
  }
  if (h.month == 9 && h.day == 27) {
    return (
      '٢٧ رمضان',
      '27 Ramadan',
      'من الليالي التي يُتحرّى فيها ليلة القدر في العشر الأواخر، ولا يُجزم بتعيينها.',
      'One of the odd nights sought for Laylat al-Qadr in the last ten nights; its exact night is not certain.',
    );
  }
  if (h.month == 10 && h.day == 1) {
    return (
      'عيد الفطر',
      'Eid al-Fitr',
      'يُحرَّم صيامه.',
      'Fasting is prohibited.',
    );
  }
  if (h.month == 12 && h.day == 9) {
    return (
      'يوم عرفة',
      'Day of Arafah',
      'التاسع من ذي الحجة.',
      '9 Dhul Hijjah.',
    );
  }
  if (h.month == 12 && h.day == 10) {
    return (
      'عيد الأضحى',
      'Eid al-Adha',
      'يُحرَّم صيامه.',
      'Fasting is prohibited.',
    );
  }
  if (h.month == 12 && h.day >= 11 && h.day <= 13) {
    return (
      'أيام التشريق',
      'Days of Tashreeq',
      'أيام أكل وشرب وذكر لله.',
      'Days of eating, drinking and remembrance of Allah.',
    );
  }
  return null;
}

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime? _anchor; // any day inside the displayed month
  bool _hijriMode = true;

  List<DateTime> _monthDays(AppState app, DateTime anchor) {
    if (!_hijriMode) {
      final n = DateTime(anchor.year, anchor.month + 1, 0).day;
      return [
        for (var d = 1; d <= n; d++) DateTime(anchor.year, anchor.month, d),
      ];
    }
    final h = app.hijriOf(anchor);
    final first = DateTime(anchor.year, anchor.month, anchor.day - (h.day - 1));
    final out = <DateTime>[];
    for (var i = 0; i < 31; i++) {
      final d = DateTime(first.year, first.month, first.day + i);
      final hd = app.hijriOf(d);
      if (hd.month != h.month || hd.year != h.year) break;
      out.add(d);
    }
    return out;
  }

  void _shift(AppState app, int dir) {
    final a = _anchor!;
    setState(() {
      if (!_hijriMode) {
        _anchor = DateTime(a.year, a.month + dir, 1);
      } else {
        final days = _monthDays(app, a);
        _anchor = dir > 0
            ? DateTime(days.last.year, days.last.month, days.last.day + 1)
            : DateTime(days.first.year, days.first.month, days.first.day - 1);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final f = context.fmt;
    final n = app.nowAtPlace;
    final today = DateTime(n.year, n.month, n.day);
    _anchor ??= today;
    final days = _monthDays(app, _anchor!);
    final engine = app.fasting;
    final firstH = app.hijriOf(days.first);
    final title = _hijriMode
        ? '${f.hijriMonth(firstH.month)} ${f.digits(firstH.year)}'
        : '${f.gregMonth(_anchor!.month)} ${f.digits(_anchor!.year)}';
    final lead = (days.first.weekday + 1) % 7; // Saturday-first week
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('التقويم', 'Calendar')),
        actions: [
          IconButton(
            tooltip: context.tr('اليوم', 'Today'),
            icon: const Icon(Icons.today),
            onPressed: () => setState(() => _anchor = today),
          ),
          IconButton(
            tooltip: context.tr('ضبط التاريخ الهجري', 'Adjust Hijri date'),
            icon: const Icon(Icons.tune),
            onPressed: () => _adjust(context, app),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(ZSpace.m),
        children: [
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(
                value: true,
                label: Text(context.tr('هجري', 'Hijri')),
              ),
              ButtonSegment(
                value: false,
                label: Text(context.tr('ميلادي', 'Gregorian')),
              ),
            ],
            selected: {_hijriMode},
            onSelectionChanged: (s) => setState(() {
              _hijriMode = s.first;
              _anchor = today;
            }),
          ),
          const SizedBox(height: ZSpace.s),
          Row(
            children: [
              IconButton(
                onPressed: () => _shift(app, -1),
                icon: const Icon(Icons.chevron_right),
                tooltip: context.tr('الشهر السابق', 'Previous month'),
              ),
              Expanded(
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              IconButton(
                onPressed: () => _shift(app, 1),
                icon: const Icon(Icons.chevron_left),
                tooltip: context.tr('الشهر التالي', 'Next month'),
              ),
            ],
          ),
          Row(
            children: [
              for (final w in [6, 7, 1, 2, 3, 4, 5])
                Expanded(
                  child: Center(
                    child: Text(
                      f.weekday(w).replaceFirst('ال', '').substring(0, 3),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
            children: [
              for (var i = 0; i < lead; i++) const SizedBox.shrink(),
              for (final d in days)
                _Cell(
                  day: d,
                  today: today,
                  engine: engine,
                  hijriMode: _hijriMode,
                  onTap: () => _detail(context, app, d),
                ),
            ],
          ),
          const SizedBox(height: ZSpace.m),
          Wrap(
            spacing: 12,
            children: [
              _Legend(
                color: Theme.of(context).colorScheme.primary,
                label: context.tr('صيام مستحب', 'Recommended fast'),
              ),
              _Legend(
                color: ZColors.gold,
                label: context.tr('رمضان', 'Ramadan'),
              ),
              _Legend(
                color: Theme.of(context).colorScheme.error,
                label: context.tr('يُمنع صيامه', 'Fasting prohibited'),
              ),
            ],
          ),
          const SizedBox(height: ZSpace.m),
          const EstimateNote(),
          if (app.hijriAdjust != 0)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                context.tr(
                  'التقويم مضبوط يدويًا بمقدار ${f.digits(app.hijriAdjust)} يوم.',
                  'Calendar manually adjusted by ${f.digits(app.hijriAdjust)} day(s).',
                ),
                style: TextStyle(color: Theme.of(context).colorScheme.primary),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _adjust(BuildContext context, AppState app) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) {
          final v = app.hijriAdjust;
          return AlertDialog(
            title: Text(ctx.tr('ضبط التاريخ الهجري', 'Adjust Hijri date')),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  ctx.tr(
                    'إن أعلنت جهة بلدك الرسمية تاريخًا مختلفًا، صحّح الفرق هنا. التعديل يدوي ولا يتغير تلقائيًا.',
                    'If your country\'s official authority announced a different date, correct the difference here. This is manual and never changes by itself.',
                  ),
                ),
                const SizedBox(height: ZSpace.m),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      onPressed: () async {
                        await app.setHijriAdjust(v - 1);
                        set(() {});
                      },
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text(
                      ctx.fmt.digits(v > 0 ? '+$v' : '$v'),
                      style: Theme.of(ctx).textTheme.headlineSmall,
                    ),
                    IconButton(
                      onPressed: () async {
                        await app.setHijriAdjust(v + 1);
                        set(() {});
                      },
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(ctx.tr('تم', 'Done')),
              ),
            ],
          );
        },
      ),
    );
  }

  void _detail(BuildContext context, AppState app, DateTime d) {
    final f = context.fmt;
    final fd = app.fasting.evaluate(d);
    final ev = islamicEvent(fd.hijri);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(ZSpace.l, 0, ZSpace.l, ZSpace.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(f.longDate(d), style: Theme.of(ctx).textTheme.titleMedium),
            Text(
              '${f.hijri(fd.hijri.year, fd.hijri.month, fd.hijri.day)} — ${app.hijriAdjust != 0 ? ctx.tr('مضبوط يدويًا', 'manually adjusted') : ctx.tr('تقديري', 'estimated')}',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
            const SizedBox(height: ZSpace.m),
            if (ev != null) ...[
              Text(
                ctx.isAr ? ev.$1 : ev.$2,
                style: Theme.of(ctx).textTheme.titleSmall,
              ),
              Text(ctx.isAr ? ev.$3 : ev.$4),
              const SizedBox(height: ZSpace.s),
            ],
            if (fd.prohibition != null)
              Text(
                prohibitionText(ctx, fd.prohibition!),
                style: TextStyle(
                  color: Theme.of(ctx).colorScheme.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            for (final o in fd.occasions) ...[
              Text(
                occasionTitle(ctx, o),
                style: Theme.of(ctx).textTheme.titleSmall,
              ),
              Text(occasionExplain(ctx, o)),
              const SizedBox(height: 6),
            ],
            if (fd.notes.contains(FastingNote.tashreeqPilgrimException))
              Text(
                ctx.tr(
                  'يرى بعض العلماء جواز صيامها للحاج المتمتع أو القارن الذي لم يجد الهدي؛ لا يُطبَّق ذلك تلقائيًا هنا، فاسأل أهل العلم.',
                  'Some scholars allow a pilgrim who has no sacrificial animal to fast these days; this is not applied automatically here, ask a scholar.',
                ),
              ),
            if (ev == null && fd.occasions.isEmpty && fd.prohibition == null)
              Text(ctx.tr('لا مناسبة خاصة.', 'No special occasion.')),
          ],
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.day,
    required this.today,
    required this.engine,
    required this.hijriMode,
    required this.onTap,
  });
  final DateTime day, today;
  final FastingCalendarEngine engine;
  final bool hijriMode;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final f = context.fmt;
    final cs = Theme.of(context).colorScheme;
    final fd = engine.evaluate(day);
    final isToday = day == today;
    Color? dot;
    if (fd.isProhibited) {
      dot = cs.error;
    } else if (fd.occasions.contains(FastingOccasion.ramadan)) {
      dot = ZColors.gold;
    } else if (fd.occasions.isNotEmpty) {
      dot = cs.primary;
    }
    final big = hijriMode ? fd.hijri.day : day.day;
    final small = hijriMode ? day.day : fd.hijri.day;
    return Semantics(
      button: true,
      label:
          '${f.longDate(day)}, ${f.hijri(fd.hijri.year, fd.hijri.month, fd.hijri.day)}',
      child: InkWell(
        borderRadius: BorderRadius.circular(ZRadius.chip),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(ZRadius.chip),
            color: isToday ? cs.primaryContainer : null,
            border: isToday ? Border.all(color: cs.primary) : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                f.digits(big),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              Text(
                f.digits(small),
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 2),
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: dot ?? Colors.transparent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});
  final Color color;
  final String label;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      ),
      const SizedBox(width: 4),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}
