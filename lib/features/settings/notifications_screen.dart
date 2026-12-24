import 'package:flutter/material.dart';
import 'package:zad_core/zad_core.dart';

import '../../app/app_state.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../prayer/prayer_names.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});
  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  bool? _allowed;
  bool? _exact;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final app = context.app;
    final a = await app.notifications.areEnabled();
    final e = await app.notifications.canScheduleExact();
    if (mounted) {
      setState(() {
        _allowed = a;
        _exact = e;
      });
    }
  }

  Future<void> _toggle(NotifCategory c, bool on) async {
    final app = context.app;
    if (on && _allowed != true) {
      final ok = await app.notifications.requestPermission();
      await _refresh();
      if (!ok) {
        if (mounted) {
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

  Future<void> _pickTime(NotifCategory c, int fallback) async {
    final app = context.app;
    final m = app.notifConfig.minutesOf(c, fallback);
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60),
    );
    if (t != null) await app.setNotifMinutes(c, t.hour * 60 + t.minute);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final cfg = app.notifConfig;
    final f = context.fmt;
    Widget cat(
      NotifCategory c,
      String ar,
      String en, {
      int? timeFallback,
    }) => SwitchListTile(
      title: Text(context.tr(ar, en)),
      subtitle: timeFallback == null
          ? null
          : InkWell(
              onTap: () => _pickTime(c, timeFallback),
              child: Text(
                '${context.tr('الوقت', 'Time')}: ${f.time(DateTime(2000, 1, 1, cfg.minutesOf(c, timeFallback) ~/ 60, cfg.minutesOf(c, timeFallback) % 60))}  ✎',
              ),
            ),
      value: cfg.enabled.contains(c),
      onChanged: (v) => _toggle(c, v),
    );
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('الإشعارات', 'Notifications'))),
      body: ListView(
        padding: const EdgeInsets.all(ZSpace.m),
        children: [
          Card(
            color: _allowed == false
                ? Theme.of(context).colorScheme.errorContainer
                : Theme.of(context).colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(ZSpace.m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _allowed == null
                        ? '…'
                        : _allowed!
                        ? context.tr(
                            'إذن الإشعارات ممنوح',
                            'Notification permission granted',
                          )
                        : context.tr(
                            'إذن الإشعارات غير ممنوح',
                            'Notification permission not granted',
                          ),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  if (_allowed == false)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: FilledButton(
                        onPressed: () async {
                          await app.notifications.requestPermission();
                          await _refresh();
                        },
                        child: Text(
                          context.tr('طلب الإذن', 'Request permission'),
                        ),
                      ),
                    ),
                  const SizedBox(height: 6),
                  Text(
                    context.tr(
                      'كل الإشعارات متوقفة افتراضيًا ولا تُجدول إلا ما تفعّله. قد يؤخّر أندرويد أو موفّر البطارية بعض التنبيهات بدقائق؛ لا نضمن التوقيت الدقيق.',
                      'All notifications are off by default and only what you enable is scheduled. Android or battery savers may delay alerts by minutes; exact timing is not guaranteed.',
                    ),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _exact == true
                        ? context.tr(
                            'التنبيهات الدقيقة مسموحة.',
                            'Exact alarms are allowed.',
                          )
                        : context.tr(
                            'التنبيهات الدقيقة غير مفعّلة؛ تُستخدم تنبيهات تقريبية.',
                            'Exact alarms are not enabled; approximate alarms are used.',
                          ),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (_exact == false)
                    TextButton(
                      onPressed: () async {
                        await app.notifications.requestExactAccess();
                        await _refresh();
                      },
                      child: Text(
                        context.tr(
                          'السماح بالتنبيهات الدقيقة (اختياري)',
                          'Allow exact alarms (optional)',
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: ZSpace.m),
          cat(NotifCategory.prayer, 'مواقيت الصلاة', 'Prayer times'),
          if (cfg.enabled.contains(NotifCategory.prayer))
            Padding(
              padding: const EdgeInsetsDirectional.only(start: ZSpace.m),
              child: Wrap(
                spacing: 8,
                children: [
                  for (final p in Prayer.values.where(
                    (p) => p != Prayer.sunrise,
                  ))
                    FilterChip(
                      label: Text(prayerName(context, p)),
                      selected: cfg.prayers.contains(p),
                      onSelected: (v) => app.setNotifPrayer(p, v),
                    ),
                ],
              ),
            ),
          if (app.place == null)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                context.tr(
                  'تذكيرات الصلاة تحتاج تحديد الموقع.',
                  'Prayer reminders need a location.',
                ),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          cat(
            NotifCategory.fasting,
            'تذكير الصيام (مساء اليوم السابق)',
            'Fasting reminder (evening before)',
            timeFallback: 20 * 60,
          ),
          cat(NotifCategory.suhoor, 'السحور', 'Suhoor'),
          cat(NotifCategory.iftar, 'الإفطار', 'Iftar'),
          cat(
            NotifCategory.adhkarMorning,
            'أذكار الصباح',
            'Morning adhkar',
            timeFallback: 6 * 60,
          ),
          cat(
            NotifCategory.adhkarEvening,
            'أذكار المساء',
            'Evening adhkar',
            timeFallback: 17 * 60,
          ),
          cat(
            NotifCategory.quran,
            'وردي من القرآن',
            'Quran portion',
            timeFallback: 21 * 60,
          ),
          cat(
            NotifCategory.occasion,
            'المناسبات الإسلامية (تقديرية)',
            'Islamic occasions (estimated)',
          ),
          cat(NotifCategory.custom, 'تذكيراتي الخاصة', 'My own reminders'),
          if (cfg.enabled.contains(NotifCategory.custom)) ...[
            for (final r in cfg.custom)
              ListTile(
                title: Text(r.title),
                subtitle: Text(f.time(DateTime(2000, 1, 1, r.hour, r.minute))),
                trailing: IconButton(
                  tooltip: context.tr('حذف', 'Delete'),
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => app.removeCustomReminder(r.id),
                ),
              ),
            TextButton.icon(
              icon: const Icon(Icons.add),
              label: Text(context.tr('تذكير جديد', 'New reminder')),
              onPressed: _addCustom,
            ),
          ],
          const SizedBox(height: ZSpace.m),
          Text(
            context.tr(
              'عدد التنبيهات المجدولة في آخر تحديث: ${app.lastScheduleNote.isEmpty ? '0' : app.lastScheduleNote}',
              'Scheduled at last refresh: ${app.lastScheduleNote.isEmpty ? '0' : app.lastScheduleNote}',
            ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          Text(
            context.tr(
              'تُجدول الإشعارات لأسبوعين قادمين وتتجدد كلما فتحت التطبيق. افتح التطبيق مرة كل أسبوعين على الأقل.',
              'Notifications are scheduled for the next two weeks and renewed whenever you open the app. Open the app at least every two weeks.',
            ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Future<void> _addCustom() async {
    final app = context.app;
    final c = TextEditingController();
    final title = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('نص التذكير', 'Reminder text')),
        content: TextField(controller: c, autofocus: true, maxLength: 60),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.tr('إلغاء', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, c.text.trim()),
            child: Text(ctx.tr('التالي', 'Next')),
          ),
        ],
      ),
    );
    c.dispose();
    if (title == null || title.isEmpty || !mounted) return;
    final t = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
    );
    if (t != null) await app.addCustomReminder(title, t.hour, t.minute);
  }
}
