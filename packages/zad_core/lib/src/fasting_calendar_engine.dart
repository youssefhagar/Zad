import 'hijri_date.dart';

/// Why a day matters for fasting. Display text belongs in the app's ARB files.
enum FastingOccasion {
  ramadan,
  monday,
  thursday,
  whiteDay,
  chosenMonthlyDay,
  alternateDay,
  arafah,
  tasua,
  ashura,
  dhulHijjahFirstNine,
  shawwalSix,
  shaban,
}

enum Prohibition { eidAlFitr, eidAlAdha, tashreeq }

/// Points the UI must show, because the matter has detail or disagreement.
enum FastingNote {
  /// Tashreeq: some schools allow a pilgrim (tamattu'/qiran) who has no
  /// sacrificial animal to fast these days. Not applied to reminders.
  tashreeqPilgrimException,

  /// Arafah fasting is generally not encouraged for the pilgrim at Arafah.
  arafahNotForPilgrim,

  /// Scholars differ about voluntary fasting after mid-Sha'ban for someone
  /// with no established habit.
  afterMidShabanDisputed,
}

class FastingPreferences {
  const FastingPreferences({
    this.mondays = true,
    this.thursdays = true,
    this.whiteDays = true,
    this.chosenMonthlyDays = const {},
    this.alternateDayStart,
    this.shaban = false,
    this.dhulHijjahFirstNine = true,
    this.shawwalSix = true,
    this.shawwalDaysCompleted = 0,
    this.hijriAdjustmentDays = 0,
  });

  final bool mondays;
  final bool thursdays;
  final bool whiteDays;

  /// Hijri days of the month picked for "three days a month".
  final Set<int> chosenMonthlyDays;

  /// First fasting day of an alternate-day routine; null means off.
  final DateTime? alternateDayStart;
  final bool shaban;
  final bool dhulHijjahFirstNine;
  final bool shawwalSix;

  /// Shawwal days already fasted in the Hijri year being evaluated.
  final int shawwalDaysCompleted;
  final int hijriAdjustmentDays;
}

class FastingDay {
  const FastingDay({
    required this.date,
    required this.hijri,
    required this.occasions,
    required this.notes,
    this.prohibition,
  });

  final DateTime date;
  final HijriDate hijri;
  final Set<FastingOccasion> occasions;
  final Set<FastingNote> notes;
  final Prohibition? prohibition;

  bool get isProhibited => prohibition != null;

  /// True only when an ordinary voluntary-fast reminder may be sent.
  bool get shouldRemindVoluntary =>
      !isProhibited &&
      occasions.isNotEmpty &&
      !occasions.contains(FastingOccasion.ramadan);
}

class FastingCalendarEngine {
  const FastingCalendarEngine([this.preferences = const FastingPreferences()]);

  final FastingPreferences preferences;

  FastingDay evaluate(DateTime input) {
    final date = DateTime.utc(input.year, input.month, input.day);
    final hijri = HijriDate.fromGregorian(
      date,
      adjustmentDays: preferences.hijriAdjustmentDays,
    );
    final prohibition = _prohibition(hijri);
    return FastingDay(
      date: date,
      hijri: hijri,
      prohibition: prohibition,
      occasions: prohibition != null ? const {} : _occasions(date, hijri),
      notes: _notes(hijri),
    );
  }

  /// Days from [from] (inclusive) that qualify for a voluntary reminder.
  List<FastingDay> upcoming(DateTime from, {int days = 60}) => [
        for (var i = 0; i < days; i++)
          evaluate(DateTime.utc(from.year, from.month, from.day + i)),
      ].where((d) => d.shouldRemindVoluntary).toList();

  Prohibition? _prohibition(HijriDate h) {
    if (h.month == 10 && h.day == 1) return Prohibition.eidAlFitr;
    if (h.month == 12 && h.day == 10) return Prohibition.eidAlAdha;
    if (h.month == 12 && h.day >= 11 && h.day <= 13) {
      return Prohibition.tashreeq;
    }
    return null;
  }

  Set<FastingOccasion> _occasions(DateTime date, HijriDate h) {
    // Ramadan is obligatory, so no voluntary labels apply inside it.
    if (h.month == 9) return {FastingOccasion.ramadan};

    final p = preferences;
    final start = p.alternateDayStart;
    return {
      if (p.mondays && date.weekday == DateTime.monday) FastingOccasion.monday,
      if (p.thursdays && date.weekday == DateTime.thursday)
        FastingOccasion.thursday,
      if (p.whiteDays && h.day >= 13 && h.day <= 15) FastingOccasion.whiteDay,
      if (p.chosenMonthlyDays.contains(h.day)) FastingOccasion.chosenMonthlyDay,
      if (start != null && _isAlternateDay(start, date))
        FastingOccasion.alternateDay,
      if (h.month == 12 && h.day == 9) FastingOccasion.arafah,
      if (h.month == 1 && h.day == 9) FastingOccasion.tasua,
      if (h.month == 1 && h.day == 10) FastingOccasion.ashura,
      if (p.dhulHijjahFirstNine && h.month == 12 && h.day <= 9)
        FastingOccasion.dhulHijjahFirstNine,
      if (p.shawwalSix && h.month == 10 && p.shawwalDaysCompleted < 6)
        FastingOccasion.shawwalSix,
      if (p.shaban && h.month == 8) FastingOccasion.shaban,
    };
  }

  bool _isAlternateDay(DateTime start, DateTime date) {
    final first = DateTime.utc(start.year, start.month, start.day);
    final diff = date.difference(first).inDays;
    return diff >= 0 && diff.isEven;
  }

  Set<FastingNote> _notes(HijriDate h) => {
        if (h.month == 12 && h.day >= 11 && h.day <= 13)
          FastingNote.tashreeqPilgrimException,
        if (h.month == 12 && h.day == 9) FastingNote.arafahNotForPilgrim,
        if (h.month == 8 && h.day > 15) FastingNote.afterMidShabanDisputed,
      };
}
