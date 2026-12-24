import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:zad_core/zad_core.dart';

import 'zone_service.dart';

/// Schedules the planner's output with flutter_local_notifications.
/// Android may delay inexact alarms and OEM battery savers can suppress them;
/// exact alarms are used only if the user has granted that special access.
class NotificationService {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _channelNames = {
    NotifCategory.prayer: ('zad_prayer', 'الصلاة', 'Prayer times'),
    NotifCategory.fasting: ('zad_fasting', 'الصيام', 'Fasting'),
    NotifCategory.suhoor: ('zad_suhoor', 'السحور', 'Suhoor'),
    NotifCategory.iftar: ('zad_iftar', 'الإفطار', 'Iftar'),
    NotifCategory.adhkarMorning: ('zad_adhkar', 'الأذكار', 'Adhkar'),
    NotifCategory.adhkarEvening: ('zad_adhkar', 'الأذكار', 'Adhkar'),
    NotifCategory.quran: ('zad_quran', 'القرآن', 'Quran'),
    NotifCategory.occasion: ('zad_occasion', 'المناسبات', 'Occasions'),
    NotifCategory.custom: ('zad_custom', 'تذكيراتي', 'My reminders'),
  };

  Future<void> init() async {
    if (_ready) return;
    ZoneService.ensure();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_zad'),
      ),
    );
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      final seen = <String>{};
      for (final c in _channelNames.values) {
        if (!seen.add(c.$1)) continue;
        await android.createNotificationChannel(
          AndroidNotificationChannel(
            c.$1,
            c.$2,
            description: c.$3,
            importance: Importance.defaultImportance,
          ),
        );
      }
    }
    _ready = true;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  Future<bool> areEnabled() async =>
      (await _android?.areNotificationsEnabled()) ?? false;
  Future<bool> requestPermission() async =>
      (await _android?.requestNotificationsPermission()) ?? false;
  Future<bool> canScheduleExact() async =>
      (await _android?.canScheduleExactNotifications()) ?? false;
  Future<void> requestExactAccess() async =>
      _android?.requestExactAlarmsPermission();

  Future<void> cancelAll() async {
    await init();
    await _plugin.cancelAllPendingNotifications();
  }

  /// Replaces everything ZAD scheduled with [plan]. Ids are stable, so this is idempotent.
  Future<int> replaceAll(List<PlannedNotification> plan) async {
    await init();
    await _plugin.cancelAllPendingNotifications();
    if (!await areEnabled()) return 0;
    final mode = await canScheduleExact()
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    var n = 0;
    // Android caps pending alarms per app (about 500); the planner's horizon stays far below that.
    for (final p in plan.take(450)) {
      final ch = _channelNames[p.category]!;
      await _plugin.zonedSchedule(
        id: p.id,
        scheduledDate: tz.TZDateTime.from(p.whenUtc, tz.UTC),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            ch.$1,
            ch.$2,
            channelDescription: ch.$3,
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
        ),
        androidScheduleMode: mode,
        title: p.title,
        body: p.body.isEmpty ? null : p.body,
      );
      n++;
    }
    return n;
  }
}
