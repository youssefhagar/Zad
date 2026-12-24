import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_state.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../core/widgets/zad_widgets.dart';
import '../prayer/prayer_settings_screen.dart';
import 'notifications_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('الإعدادات', 'Settings'))),
      body: ListView(
        children: [
          SectionTitle(context.tr('المظهر واللغة', 'Appearance & language')),
          ListTile(
            title: Text(context.tr('اللغة', 'Language')),
            trailing: SegmentedButton<String>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 'ar', label: Text('العربية')),
                ButtonSegment(value: 'en', label: Text('English')),
              ],
              selected: {app.lang},
              onSelectionChanged: (s) => app.setLang(s.first),
            ),
          ),
          ListTile(
            title: Text(context.tr('السمة', 'Theme')),
            trailing: SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: ThemeMode.system,
                  label: Text(context.tr('النظام', 'Auto')),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  label: Text(context.tr('فاتح', 'Light')),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  label: Text(context.tr('داكن', 'Dark')),
                ),
              ],
              selected: {app.themeMode},
              onSelectionChanged: (s) => app.setTheme(s.first),
            ),
          ),
          SwitchListTile(
            title: Text(
              context.tr(
                'الأرقام الهندية (٠١٢) في العربية',
                'Arabic-Indic digits in Arabic',
              ),
            ),
            value: app.arabicDigits,
            onChanged: app.setArabicDigits,
          ),
          SwitchListTile(
            title: Text(context.tr('نظام 24 ساعة', '24-hour time')),
            value: app.use24h,
            onChanged: app.setUse24h,
          ),
          SectionTitle(context.tr('الصلاة والتقويم', 'Prayer & calendar')),
          ListTile(
            leading: const Icon(Icons.access_time),
            title: Text(
              context.tr('إعدادات مواقيت الصلاة', 'Prayer time settings'),
            ),
            subtitle: Text(
              app.place?.name ?? context.tr('الموقع غير محدد', 'No location'),
            ),
            onTap: () => pushZ(context, const PrayerSettingsScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.calendar_month),
            title: Text(
              context.tr('ضبط التاريخ الهجري', 'Hijri date correction'),
            ),
            subtitle: Text(
              app.hijriAdjust == 0
                  ? context.tr('بلا تعديل (تقديري)', 'None (estimated)')
                  : context.tr(
                      '${context.fmt.digits(app.hijriAdjust)} يوم (يدوي)',
                      '${app.hijriAdjust} day(s) (manual)',
                    ),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: '−',
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: () => app.setHijriAdjust(app.hijriAdjust - 1),
                ),
                IconButton(
                  tooltip: '+',
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () => app.setHijriAdjust(app.hijriAdjust + 1),
                ),
              ],
            ),
          ),
          SectionTitle(context.tr('الإشعارات', 'Notifications')),
          ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: Text(
              context.tr('إعدادات الإشعارات', 'Notification settings'),
            ),
            onTap: () => pushZ(context, const NotificationSettingsScreen()),
          ),
          SectionTitle(context.tr('بياناتي', 'My data')),
          ListTile(
            leading: const Icon(Icons.upload_file),
            title: Text(
              context.tr(
                'نسخ احتياطي (نسخ إلى الحافظة)',
                'Backup (copy to clipboard)',
              ),
            ),
            subtitle: Text(
              context.tr(
                'ملف JSON بكل بياناتك. احفظه في مكان آمن.',
                'A JSON document with all your data. Keep it somewhere safe.',
              ),
            ),
            onTap: () async {
              await Clipboard.setData(
                ClipboardData(text: app.settings.exportJson()),
              );
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      context.tr(
                        'نُسخت النسخة الاحتياطية إلى الحافظة',
                        'Backup copied to clipboard',
                      ),
                    ),
                  ),
                );
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.download),
            title: Text(
              context.tr('استعادة من نسخة احتياطية', 'Restore from backup'),
            ),
            subtitle: Text(
              context.tr(
                'تستبدل بياناتك الحالية',
                'Replaces your current data',
              ),
            ),
            onTap: () => _restore(context),
          ),
          ListTile(
            leading: Icon(
              Icons.delete_forever_outlined,
              color: Theme.of(context).colorScheme.error,
            ),
            title: Text(
              context.tr('مسح كل بياناتي', 'Erase all my data'),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            onTap: () => _erase(context),
          ),
          const SizedBox(height: ZSpace.xl),
        ],
      ),
    );
  }

  Future<void> _restore(BuildContext context) async {
    final app = context.app;
    final c = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('الصق النسخة الاحتياطية', 'Paste your backup')),
        content: TextField(
          controller: c,
          maxLines: 6,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.tr('إلغاء', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, c.text),
            child: Text(ctx.tr('استعادة', 'Restore')),
          ),
        ],
      ),
    );
    c.dispose();
    if (text == null || text.trim().isEmpty || !context.mounted) return;
    final ok = await _confirm(
      context,
      context.tr('استبدال بياناتك الحالية؟', 'Replace your current data?'),
      context.tr(
        'ستُستبدل كل بياناتك بمحتوى النسخة.',
        'All your data will be replaced by the backup.',
      ),
    );
    if (!ok || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final okMsg = context.tr('تمت الاستعادة', 'Restored');
    final badMsg = context.tr(
      'الملف ليس نسخة احتياطية صالحة لزاد. لم يتغير شيء.',
      'Not a valid ZAD backup. Nothing was changed.',
    );
    try {
      await app.restoreBackup(text);
      messenger.showSnackBar(SnackBar(content: Text(okMsg)));
    } on FormatException {
      messenger.showSnackBar(SnackBar(content: Text(badMsg)));
    }
  }

  Future<void> _erase(BuildContext context) async {
    final app = context.app;
    final ok = await _confirm(
      context,
      context.tr('مسح كل البيانات؟', 'Erase all data?'),
      context.tr(
        'تُحذف الإعدادات والعلامات والسجلات والتذكيرات نهائيًا من هذا الجهاز.',
        'Settings, bookmarks, records and reminders are permanently deleted from this device.',
      ),
    );
    if (!ok) return;
    await app.eraseAll();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('تم مسح البيانات', 'Data erased'))),
      );
    }
  }
}

Future<bool> _confirm(BuildContext context, String title, String body) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.tr('إلغاء', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ctx.tr('متابعة', 'Continue')),
          ),
        ],
      ),
    ) ??
    false;
