import 'package:flutter/material.dart';

import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../core/widgets/zad_widgets.dart';
import '../adhkar/adhkar_screen.dart';
import '../fasting/fasting_screen.dart';
import '../qibla/qibla_screen.dart';
import '../settings/about_screen.dart';
import '../settings/settings_screen.dart';
import '../tasbeeh/tasbeeh_screen.dart';
import '../worship/worship_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final items = <(IconData, String, Widget)>[
      (
        Icons.wb_twilight,
        context.tr('الأذكار والأدعية', 'Adhkar & Duas'),
        const AdhkarScreen(),
      ),
      (
        Icons.touch_app_outlined,
        context.tr('المسبحة', 'Tasbeeh'),
        const TasbeehScreen(),
      ),
      (
        Icons.nights_stay_outlined,
        context.tr('الصيام', 'Fasting'),
        const FastingScreen(),
      ),
      (
        Icons.checklist_rtl,
        context.tr('متابعة العبادات', 'Worship tracker'),
        const WorshipScreen(),
      ),
      (
        Icons.explore_outlined,
        context.tr('القبلة', 'Qibla'),
        const QiblaScreen(),
      ),
      (
        Icons.settings_outlined,
        context.tr('الإعدادات', 'Settings'),
        const SettingsScreen(),
      ),
      (
        Icons.info_outline,
        context.tr('عن زاد والمصادر', 'About & sources'),
        const AboutScreen(),
      ),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('المزيد', 'More'))),
      body: ListView.separated(
        padding: const EdgeInsets.all(ZSpace.m),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: ZSpace.s),
        itemBuilder: (context, i) => Reveal(
          index: i,
          child: ZCard(
            onTap: () => pushZ(context, items[i].$3),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .primaryContainer,
                  child: Icon(
                    items[i].$1,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(width: ZSpace.m),
                Expanded(
                  child: Text(
                    items[i].$2,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
