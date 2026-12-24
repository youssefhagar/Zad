import '../fasting_calendar_engine.dart';
import '../hijri_date.dart';
import '../prayer/prayer_times.dart';

enum NotifCategory {
  prayer,
  fasting,
  suhoor,
  iftar,
  adhkarMorning,
  adhkarEvening,
  quran,
  occasion,
  custom,
}

class CustomReminder {
  const CustomReminder(this.id, this.title, this.hour, this.minute);
  final String id, title;
  final int hour, minute;
}

class NotifConfig {
  const NotifConfig({
    this.enabled = const {},
    this.prayers = const {
      Prayer.fajr,
      Prayer.dhuhr,
      Prayer.asr,
      Prayer.maghrib,
      Prayer.isha,
    },
    this.minutes = const {},
    this.suhoorMinutesBeforeFajr = 45,
    this.custom = const [],
  });

  /// Categories the user switched on. Everything is OFF by default.
  final Set<NotifCategory> enabled;
  final Set<Prayer> prayers;

  /// Local time of day (minutes after midnight) for the time-of-day categories.
  final Map<NotifCategory, int> minutes;
  final int suhoorMinutesBeforeFajr;
  final List<CustomReminder> custom;

  int minutesOf(NotifCategory c, int fallback) => minutes[c] ?? fallback;
}

class PlannedNotification {
  const PlannedNotification(
    this.id,
    this.whenLocal,
    this.whenUtc,
    this.category,
    this.title,
    this.body,
  );

  /// Stable per (category, local date, key): re-planning yields the same ids,
  /// so scheduling twice replaces instead of duplicating.
  final int id;

  /// Wall-clock time in the user's zone; the app layer turns it into a TZDateTime.
  final DateTime whenLocal;

  /// The same instant in UTC (what the OS alarm needs). Computed with the zone offset of that day.
  final DateTime whenUtc;
  final NotifCategory category;
  final String title, body;
}

const _prayerAr = {
  Prayer.fajr: 'الفجر',
  Prayer.sunrise: 'الشروق',
  Prayer.dhuhr: 'الظهر',
  Prayer.asr: 'العصر',
  Prayer.maghrib: 'المغرب',
  Prayer.isha: 'العشاء',
};
const _prayerEn = {
  Prayer.fajr: 'Fajr',
  Prayer.sunrise: 'Sunrise',
  Prayer.dhuhr: 'Dhuhr',
  Prayer.asr: 'Asr',
  Prayer.maghrib: 'Maghrib',
  Prayer.isha: 'Isha',
};
const _occasionAr = {
  FastingOccasion.monday: 'الاثنين',
  FastingOccasion.thursday: 'الخميس',
  FastingOccasion.whiteDay: 'من الأيام البيض',
  FastingOccasion.chosenMonthlyDay: 'يوم اخترته للصيام',
  FastingOccasion.alternateDay: 'من صيام داود (حسب جدولك)',
  FastingOccasion.arafah: 'يوم عرفة',
  FastingOccasion.tasua: 'تاسوعاء',
  FastingOccasion.ashura: 'عاشوراء',
  FastingOccasion.dhulHijjahFirstNine: 'من أوائل ذي الحجة',
  FastingOccasion.shawwalSix: 'من ست شوال',
  FastingOccasion.shaban: 'من شعبان',
  FastingOccasion.ramadan: 'رمضان',
};

int stableId(String key) {
  var h = 0x811c9dc5;
  for (final c in key.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xffffffff;
  }
  return h & 0x7fffffff;
}

/// Pure planning logic: given settings and a place, list what should be
/// scheduled. The app cancels everything it scheduled and schedules this list.
/// Nothing is planned for a category the user has not enabled, nothing for the
/// past, and no ordinary fasting reminder for a prohibited day.
class NotificationPlanner {
  static List<PlannedNotification> plan({
    required DateTime nowLocal,
    required double latitude,
    required double longitude,
    required Duration Function(DateTime day) utcOffsetOf,
    required PrayerSettings prayerSettings,
    required NotifConfig config,
    required FastingCalendarEngine fasting,
    bool arabic = true,
    int horizonDays = 14,
  }) {
    final out = <PlannedNotification>[];
    final today = DateTime(nowLocal.year, nowLocal.month, nowLocal.day);
    String p(Prayer x) => arabic ? _prayerAr[x]! : _prayerEn[x]!;

    // Wall-clock `when` values are in the place's zone. `offset` is that zone's
    // UTC offset on the day being planned (DST-aware via the caller).
    void add(
      NotifCategory c,
      String key,
      DateTime when,
      Duration offset,
      String title,
      String body,
    ) {
      if (!when.isAfter(nowLocal)) return;
      final utc = DateTime.utc(
        when.year,
        when.month,
        when.day,
        when.hour,
        when.minute,
      ).subtract(offset);
      out.add(
        PlannedNotification(
          stableId('${c.name}|${when.year}-${when.month}-${when.day}|$key'),
          when,
          utc,
          c,
          title,
          body,
        ),
      );
    }

    for (var i = 0; i < horizonDays; i++) {
      final day = DateTime(today.year, today.month, today.day + i);
      PrayerTimes? times;
      try {
        times = PrayerTimes.calculate(
          latitude: latitude,
          longitude: longitude,
          year: day.year,
          month: day.month,
          day: day.day,
          settings: prayerSettings,
        );
      } on PrayerCalculationException {
        times = null;
      }
      final off = utcOffsetOf(day);
      DateTime local(DateTime utc) {
        final t = utc.add(off);
        return DateTime(t.year, t.month, t.day, t.hour, t.minute);
      }

      final fday = fasting.evaluate(day);

      if (times != null && config.enabled.contains(NotifCategory.prayer)) {
        for (final pr in config.prayers) {
          add(
            NotifCategory.prayer,
            pr.name,
            local(times.at(pr)),
            off,
            arabic ? 'حان وقت ${p(pr)}' : 'It is time for ${p(pr)}',
            arabic ? 'حسب الحساب في موقعك' : 'Calculated for your location',
          );
        }
      }

      if (fday.shouldRemindVoluntary ||
          (fday.occasions.contains(FastingOccasion.ramadan) &&
              !fday.isProhibited)) {
        final isRamadan = fday.occasions.contains(FastingOccasion.ramadan);
        final label = fday.occasions
            .map((o) => _occasionAr[o])
            .whereType<String>()
            .join('، ');
        if (!isRamadan && config.enabled.contains(NotifCategory.fasting)) {
          // evening before the fast
          final eve = DateTime(day.year, day.month, day.day - 1).add(
            Duration(minutes: config.minutesOf(NotifCategory.fasting, 20 * 60)),
          );
          add(
            NotifCategory.fasting,
            'f',
            eve,
            off,
            arabic
                ? 'غدًا يوم صيام تطوّع'
                : 'Tomorrow is a voluntary fasting day',
            arabic ? label : fday.occasions.map((o) => o.name).join(', '),
          );
        }
        if (times != null && fday.occasions.isNotEmpty) {
          if (config.enabled.contains(NotifCategory.suhoor)) {
            add(
              NotifCategory.suhoor,
              's',
              local(
                times.fajr,
              ).subtract(Duration(minutes: config.suhoorMinutesBeforeFajr)),
              off,
              arabic ? 'وقت السحور' : 'Suhoor time',
              arabic
                  ? 'الفجر حسب الحساب ${_hm(local(times.fajr))}'
                  : 'Calculated Fajr ${_hm(local(times.fajr))}',
            );
          }
          if (config.enabled.contains(NotifCategory.iftar)) {
            add(
              NotifCategory.iftar,
              'i',
              local(times.maghrib),
              off,
              arabic ? 'حان وقت الإفطار' : 'Iftar time',
              arabic
                  ? 'المغرب حسب الحساب في موقعك'
                  : 'Calculated Maghrib for your location',
            );
          }
        }
      }

      final h = HijriDate.fromGregorian(
        day,
        adjustmentDays: fasting.preferences.hijriAdjustmentDays,
      );
      if (config.enabled.contains(NotifCategory.occasion)) {
        final name = _majorOccasion(h);
        if (name != null) {
          final eve = DateTime(day.year, day.month, day.day - 1, 20);
          add(
            NotifCategory.occasion,
            'o',
            eve,
            off,
            arabic ? 'غدًا: ${name.$1}' : 'Tomorrow: ${name.$2}',
            arabic
                ? 'التاريخ تقديري وقد يختلف بحسب الرؤية'
                : 'Date is estimated and may differ by moon sighting',
          );
        }
      }

      void daily(
        NotifCategory c,
        int fallbackMinutes,
        String ar,
        String en,
        String bodyAr,
        String bodyEn,
      ) {
        if (!config.enabled.contains(c)) return;
        add(
          c,
          'd',
          day.add(Duration(minutes: config.minutesOf(c, fallbackMinutes))),
          off,
          arabic ? ar : en,
          arabic ? bodyAr : bodyEn,
        );
      }

      daily(
        NotifCategory.adhkarMorning,
        6 * 60,
        'أذكار الصباح',
        'Morning adhkar',
        'ذكّر نفسك بالخير',
        'A gentle reminder',
      );
      daily(
        NotifCategory.adhkarEvening,
        17 * 60,
        'أذكار المساء',
        'Evening adhkar',
        'ذكّر نفسك بالخير',
        'A gentle reminder',
      );
      daily(
        NotifCategory.quran,
        21 * 60,
        'وردك من القرآن',
        'Your Quran portion',
        'متى تيسّر لك',
        'Whenever you can',
      );

      if (config.enabled.contains(NotifCategory.custom)) {
        for (final r in config.custom) {
          add(
            NotifCategory.custom,
            r.id,
            day.add(Duration(hours: r.hour, minutes: r.minute)),
            off,
            r.title,
            '',
          );
        }
      }
    }
    out.sort((a, b) => a.whenLocal.compareTo(b.whenLocal));
    return out;
  }

  static String _hm(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  static (String, String)? _majorOccasion(HijriDate h) {
    if (h.month == 9 && h.day == 1) {
      return ('أول رمضان (تقديري)', 'Start of Ramadan (estimated)');
    }
    if (h.month == 10 && h.day == 1) {
      return ('عيد الفطر (تقديري)', 'Eid al-Fitr (estimated)');
    }
    if (h.month == 12 && h.day == 9) return ('يوم عرفة', 'Day of Arafah');
    if (h.month == 12 && h.day == 10) {
      return ('عيد الأضحى (تقديري)', 'Eid al-Adha (estimated)');
    }
    if (h.month == 1 && h.day == 1) {
      return ('رأس السنة الهجرية', 'Islamic New Year');
    }
    if (h.month == 1 && h.day == 10) return ('عاشوراء', 'Ashura');
    return null;
  }
}
