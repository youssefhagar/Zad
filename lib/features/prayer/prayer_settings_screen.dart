import 'package:flutter/material.dart';
import 'package:zad_core/zad_core.dart';

import '../../app/app_state.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import 'place_picker.dart';
import 'prayer_names.dart';

class PrayerSettingsScreen extends StatelessWidget {
  const PrayerSettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final ps = app.prayerSettings;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('إعدادات الصلاة', 'Prayer settings')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(ZSpace.m),
        children: [
          ListTile(
            leading: const Icon(Icons.place_outlined),
            title: Text(app.place?.name ?? context.tr('لم يُحدَّد', 'Not set')),
            subtitle: Text(
              app.place == null
                  ? ''
                  : (app.place!.fromGps
                        ? context.tr(
                            'من موقعك الحالي',
                            'From your current location',
                          )
                        : context.tr('مدينة يدوية', 'Manual city')),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final gps = await showDialog<bool>(
                context: context,
                builder: (ctx) => SimpleDialog(
                  children: [
                    SimpleDialogOption(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: Text(
                        ctx.tr(
                          'استخدم موقعي الحالي',
                          'Use my current location',
                        ),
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
            },
          ),
          const Divider(),
          Text(
            context.tr('طريقة الحساب', 'Calculation method'),
            style: Theme.of(context).textTheme.titleSmall,
          ),
          RadioGroup<CalcMethod>(
            groupValue: ps.method,
            onChanged: (v) => v == null ? null : app.setMethod(v),
            child: Column(
              children: [
                for (final m in CalcMethod.values)
                  RadioListTile<CalcMethod>(
                    value: m,
                    title: Text(methodName(context, m)),
                  ),
              ],
            ),
          ),
          const Divider(),
          Text(
            context.tr('العصر', 'Asr'),
            style: Theme.of(context).textTheme.titleSmall,
          ),
          RadioGroup<Madhab>(
            groupValue: ps.madhab,
            onChanged: (v) => v == null ? null : app.setMadhab(v),
            child: Column(
              children: [
                RadioListTile<Madhab>(
                  value: Madhab.shafi,
                  title: Text(
                    context.tr(
                      'الجمهور (ظل المثل)',
                      'Standard (shadow = object)',
                    ),
                  ),
                ),
                RadioListTile<Madhab>(
                  value: Madhab.hanafi,
                  title: Text(
                    context.tr(
                      'الحنفي (ظل المثلين)',
                      'Hanafi (shadow = 2× object)',
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          Text(
            context.tr('خطوط العرض العالية', 'High latitudes'),
            style: Theme.of(context).textTheme.titleSmall,
          ),
          RadioGroup<HighLatitudeRule?>(
            groupValue: ps.highLatitudeRule,
            onChanged: (v) => app.setHighLatitudeRule(v),
            child: Column(
              children: [
                RadioListTile<HighLatitudeRule?>(
                  value: null,
                  title: Text(
                    context.tr(
                      'تلقائي (سُبع الليل فوق 48°)',
                      'Automatic (seventh of night above 48°)',
                    ),
                  ),
                ),
                RadioListTile<HighLatitudeRule?>(
                  value: HighLatitudeRule.middleOfTheNight,
                  title: Text(context.tr('منتصف الليل', 'Middle of the night')),
                ),
                RadioListTile<HighLatitudeRule?>(
                  value: HighLatitudeRule.seventhOfTheNight,
                  title: Text(context.tr('سُبع الليل', 'Seventh of the night')),
                ),
                RadioListTile<HighLatitudeRule?>(
                  value: HighLatitudeRule.twilightAngle,
                  title: Text(context.tr('زاوية الشفق', 'Twilight angle')),
                ),
              ],
            ),
          ),
          const Divider(),
          Text(
            context.tr('تعديل يدوي بالدقائق', 'Manual adjustment (minutes)'),
            style: Theme.of(context).textTheme.titleSmall,
          ),
          for (final p in Prayer.values)
            ListTile(
              title: Text(prayerName(context, p)),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: '−',
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: () =>
                        app.setAdjustment(p, (ps.adjustments[p] ?? 0) - 1),
                  ),
                  SizedBox(
                    width: 36,
                    child: Text(
                      context.fmt.digits(ps.adjustments[p] ?? 0),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  IconButton(
                    tooltip: '+',
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: () =>
                        app.setAdjustment(p, (ps.adjustments[p] ?? 0) + 1),
                  ),
                ],
              ),
            ),
          const Divider(),
          SwitchListTile(
            title: Text(context.tr('نظام 24 ساعة', '24-hour time')),
            value: app.use24h,
            onChanged: app.setUse24h,
          ),
          const SizedBox(height: ZSpace.m),
          Text(
            context.tr(
              'الطرق مأخوذة من مكتبة Adhan (رخصة MIT). التعديل اليدوي يُضاف إلى تعديلات الطريقة المدمجة.',
              'Methods come from the Adhan library (MIT). Manual adjustments are added on top of each method\'s built-in offsets.',
            ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
