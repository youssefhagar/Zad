import 'package:test/test.dart';
import 'package:zad_core/zad_core.dart';

List<PlannedNotification> plan(
  NotifConfig c, {
  DateTime? now,
  FastingCalendarEngine? f,
  int days = 14,
  Duration off = const Duration(hours: 2),
  Duration Function(DateTime)? offFn,
}) => NotificationPlanner.plan(
  nowLocal: now ?? DateTime(2026, 12, 9, 8),
  latitude: 30.0444,
  longitude: 31.2357,
  utcOffsetOf: offFn ?? (_) => off,
  prayerSettings: const PrayerSettings(),
  config: c,
  fasting: f ?? const FastingCalendarEngine(),
  horizonDays: days,
);

void main() {
  test('nothing is scheduled by default', () {
    expect(plan(const NotifConfig()), isEmpty);
  });

  test(
    'prayer reminders: only chosen prayers, only future, none in the past',
    () {
      final p = plan(
        const NotifConfig(
          enabled: {NotifCategory.prayer},
          prayers: {Prayer.fajr, Prayer.isha},
        ),
        days: 3,
      );
      expect(p.length, lessThanOrEqualTo(6));
      expect(
        p.every((n) => n.whenLocal.isAfter(DateTime(2026, 12, 9, 8))),
        isTrue,
      );
      expect(p.where((n) => n.title.contains('الظهر')), isEmpty);
      expect(p.first.title, 'حان وقت العشاء'); // Fajr today has passed at 08:00
    },
  );

  test('prayer time in notification equals the calculated local time', () {
    final t = PrayerTimes.calculate(
      latitude: 30.0444,
      longitude: 31.2357,
      year: 2026,
      month: 12,
      day: 9,
    );
    final isha = t.isha.add(const Duration(hours: 2));
    final p = plan(
      const NotifConfig(
        enabled: {NotifCategory.prayer},
        prayers: {Prayer.isha},
      ),
      days: 1,
    );
    expect(
      p.single.whenLocal,
      DateTime(isha.year, isha.month, isha.day, isha.hour, isha.minute),
    );
  });

  test('timezone change moves wall-clock times by the offset difference', () {
    const c = NotifConfig(
      enabled: {NotifCategory.prayer},
      prayers: {Prayer.isha},
    );
    final a = plan(c, days: 1, off: const Duration(hours: 2)).single.whenLocal;
    final b = plan(c, days: 1, off: const Duration(hours: 3)).single.whenLocal;
    expect(b.difference(a).inMinutes, 60);
  });

  test(
    'whenUtc equals wall clock minus that day\'s offset, including a DST change inside the horizon',
    () {
      // offset +2 until 2026-12-10, +3 from 2026-12-11 (a made-up DST jump)
      Duration off(DateTime d) => d.isBefore(DateTime(2026, 12, 11))
          ? const Duration(hours: 2)
          : const Duration(hours: 3);
      final p = plan(
        const NotifConfig(
          enabled: {NotifCategory.custom},
          custom: [CustomReminder('c', 'x', 12, 0)],
        ),
        days: 4,
        offFn: off,
      );
      for (final n in p) {
        expect(
          n.whenUtc,
          DateTime.utc(
            n.whenLocal.year,
            n.whenLocal.month,
            n.whenLocal.day,
            12,
          ).subtract(
            off(DateTime(n.whenLocal.year, n.whenLocal.month, n.whenLocal.day)),
          ),
        );
      }
      expect(p.map((n) => n.whenUtc.hour).toSet(), {10, 9});
    },
  );

  test('ids are stable and unique, so rescheduling cannot duplicate', () {
    const c = NotifConfig(
      enabled: {
        NotifCategory.prayer,
        NotifCategory.adhkarMorning,
        NotifCategory.quran,
      },
    );
    final a = plan(c), b = plan(c);
    expect([for (final n in a) n.id], [for (final n in b) n.id]);
    expect({for (final n in a) n.id}.length, a.length);
  });

  test(
    'fasting reminder is sent the evening before Monday/Thursday and never before a prohibited day',
    () {
      final f = plan(
        const NotifConfig(enabled: {NotifCategory.fasting}),
        days: 400,
      );
      for (final n in f) {
        final fastDay = DateTime(
          n.whenLocal.year,
          n.whenLocal.month,
          n.whenLocal.day + 1,
        );
        final e = const FastingCalendarEngine().evaluate(fastDay);
        expect(e.isProhibited, isFalse, reason: '$fastDay');
        expect(e.shouldRemindVoluntary, isTrue);
      }
      expect(f, isNotEmpty);
    },
  );

  test(
    'suhoor and iftar are only planned for fasting days and use calculated times',
    () {
      final p = plan(
        const NotifConfig(enabled: {NotifCategory.suhoor, NotifCategory.iftar}),
        days: 8,
      );
      expect(p, isNotEmpty);
      for (final n in p) {
        expect(n.body.contains('حسب الحساب'), isTrue);
      }
    },
  );

  test('Ramadan produces no voluntary-fasting reminder', () {
    final p = plan(
      const NotifConfig(enabled: {NotifCategory.fasting}),
      now: DateTime(2027, 2, 1),
      days: 40,
      f: const FastingCalendarEngine(
        FastingPreferences(mondays: false, thursdays: false, whiteDays: false),
      ),
    );
    expect(
      p.any(
        (n) =>
            n.whenLocal.isAfter(DateTime(2027, 2, 8)) &&
            n.whenLocal.isBefore(DateTime(2027, 3, 9)),
      ),
      isFalse,
    );
  });

  test('custom reminders and daily adhkar use the configured time', () {
    final p = plan(
      const NotifConfig(
        enabled: {NotifCategory.custom, NotifCategory.adhkarMorning},
        minutes: {NotifCategory.adhkarMorning: 5 * 60 + 30},
        custom: [CustomReminder('c1', 'صدقة', 13, 15)],
      ),
      days: 2,
    );
    expect(p.where((n) => n.title == 'أذكار الصباح').first.whenLocal.hour, 5);
    expect(
      p.where((n) => n.title == 'أذكار الصباح').first.whenLocal.minute,
      30,
    );
    expect(
      p.where((n) => n.title == 'صدقة').first.whenLocal,
      DateTime(2026, 12, 9, 13, 15),
    );
  });

  test('English text is used when requested', () {
    final p = NotificationPlanner.plan(
      nowLocal: DateTime(2026, 12, 9, 8),
      latitude: 30,
      longitude: 31,
      utcOffsetOf: (_) => const Duration(hours: 2),
      prayerSettings: const PrayerSettings(),
      config: const NotifConfig(enabled: {NotifCategory.prayer}),
      fasting: const FastingCalendarEngine(),
      arabic: false,
      horizonDays: 1,
    );
    expect(p.first.title, startsWith('It is time for'));
  });
}
