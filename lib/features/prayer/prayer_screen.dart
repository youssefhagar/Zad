import 'package:flutter/material.dart';
import 'package:zad_core/zad_core.dart';

import '../../app/app_state.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../core/widgets/zad_widgets.dart';
import '../qibla/qibla_screen.dart';
import 'place_picker.dart';
import 'prayer_names.dart';
import 'prayer_settings_screen.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});
  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  int _offsetDays = 0;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final f = context.fmt;
    final n = app.nowAtPlace;
    final day = DateTime(n.year, n.month, n.day + _offsetDays);
    final t = app.timesFor(day);
    final h = app.hijriOf(day);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('مواقيت الصلاة', 'Prayer times')),
        actions: [
          IconButton(
            tooltip: context.tr('إعدادات الصلاة', 'Prayer settings'),
            icon: const Icon(Icons.tune),
            onPressed: () => pushZ(context, const PrayerSettingsScreen()),
          ),
        ],
      ),
      body: app.place == null
          ? EmptyState(
              icon: Icons.place_outlined,
              title: context.tr('لم يُحدَّد الموقع', 'No location set'),
              message: context.tr(
                'اختر مدينتك أو اسمح بتحديد موقعك مرة واحدة لحساب المواقيت.',
                'Choose a city or allow location once to calculate times.',
              ),
              action: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FilledButton.icon(
                    onPressed: () => locateAndSave(context),
                    icon: const Icon(Icons.my_location),
                    label: Text(context.tr('استخدم موقعي', 'Use my location')),
                  ),
                  const SizedBox(height: ZSpace.s),
                  OutlinedButton.icon(
                    onPressed: () => pickCity(context),
                    icon: const Icon(Icons.location_city),
                    label: Text(context.tr('اختر مدينة', 'Choose a city')),
                  ),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(ZSpace.m),
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => setState(() => _offsetDays--),
                      icon: const Icon(Icons.chevron_right),
                      tooltip: context.tr('اليوم السابق', 'Previous day'),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            f.longDate(day),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            f.hijri(h.year, h.month, h.day),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => setState(() => _offsetDays++),
                      icon: const Icon(Icons.chevron_left),
                      tooltip: context.tr('اليوم التالي', 'Next day'),
                    ),
                  ],
                ),
                const SizedBox(height: ZSpace.s),
                InkWell(
                  onTap: () => pickCity(context),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.place_outlined, size: 18),
                        const SizedBox(width: 4),
                        Text(app.place!.name),
                      ],
                    ),
                  ),
                ),
                if (t == null)
                  ErrorStateInline(
                    message: context.tr(
                      'لا يمكن حساب المواقيت في هذا الموقع والتاريخ (نهار أو ليل قطبي).',
                      'Times cannot be calculated here on this date (polar day/night).',
                    ),
                  )
                else
                  ZCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (final p in Prayer.values)
                          _PrayerRow(
                            prayer: p,
                            time: f.time(t.local(p)),
                            isNext:
                                _offsetDays == 0 &&
                                t.next(DateTime.now().toUtc()) == p,
                            bell:
                                p != Prayer.sunrise &&
                                app.notifConfig.enabled.contains(
                                  NotifCategory.prayer,
                                ) &&
                                app.notifConfig.prayers.contains(p),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: ZSpace.m),
                Text(
                  '${context.tr('الطريقة', 'Method')}: ${methodName(context, app.prayerSettings.method)} • ${app.prayerSettings.madhab == Madhab.hanafi ? context.tr('العصر: حنفي', 'Asr: Hanafi') : context.tr('العصر: جمهور', 'Asr: standard')}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 4),
                Text(
                  context.tr(
                    'المواقيت محسوبة فلكيًا وقد تختلف دقائق عن تقويم مسجدك أو دار الإفتاء. اعتمد الجهة الرسمية في بلدك عند الاختلاف.',
                    'Times are astronomical calculations and can differ by a few minutes from your local mosque or authority. Follow your official local source when they differ.',
                  ),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: ZSpace.m),
                OutlinedButton.icon(
                  onPressed: () => pushZ(context, const QiblaScreen()),
                  icon: const Icon(Icons.explore_outlined),
                  label: Text(context.tr('اتجاه القبلة', 'Qibla direction')),
                ),
              ],
            ),
    );
  }
}

class ErrorStateInline extends StatelessWidget {
  const ErrorStateInline({super.key, required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => ZCard(
    child: Row(
      children: [
        const Icon(Icons.info_outline),
        const SizedBox(width: 8),
        Expanded(child: Text(message)),
      ],
    ),
  );
}

class _PrayerRow extends StatelessWidget {
  const _PrayerRow({
    required this.prayer,
    required this.time,
    required this.isNext,
    required this.bell,
  });
  final Prayer prayer;
  final String time;
  final bool isNext, bell;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      color: isNext ? cs.primaryContainer : Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: ZSpace.m, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Text(
              prayerName(context, prayer),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: isNext ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          if (bell)
            Icon(
              Icons.notifications_active_outlined,
              size: 18,
              color: cs.primary,
            ),
          const SizedBox(width: ZSpace.s),
          Text(time, style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    );
  }
}
