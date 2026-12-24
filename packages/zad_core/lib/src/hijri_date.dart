/// Arithmetic (tabular, civil epoch) Hijri calendar.
///
/// This is a CALCULATED estimate. It is not Umm al-Qura and not a moon
/// sighting, and can differ from an official announcement by a day or two.
class HijriDate {
  const HijriDate(this.year, this.month, this.day);

  final int year;
  final int month;
  final int day;

  static const _epochJdn = 1948440;
  static const _unixEpochJdn = 2440588;

  /// Converts the calendar day of [date] (time of day is ignored).
  ///
  /// [adjustmentDays] is the user's local correction: +1 means the local
  /// Hijri date is one day ahead of the calculation.
  factory HijriDate.fromGregorian(DateTime date, {int adjustmentDays = 0}) {
    final utc = DateTime.utc(date.year, date.month, date.day);
    final jdn =
        utc.millisecondsSinceEpoch ~/ Duration.millisecondsPerDay +
        _unixEpochJdn +
        adjustmentDays;
    final year = (30 * (jdn - _epochJdn) + 10646) ~/ 10631;
    var month = 1;
    while (month < 12 && _jdn(year, month + 1, 1) <= jdn) {
      month++;
    }
    return HijriDate(year, month, jdn - _jdn(year, month, 1) + 1);
  }

  static int _jdn(int year, int month, int day) =>
      day +
      (59 * (month - 1) + 1) ~/ 2 +
      (year - 1) * 354 +
      (3 + 11 * year) ~/ 30 +
      _epochJdn -
      1;

  @override
  bool operator ==(Object other) =>
      other is HijriDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => '$year-$month-$day';
}
