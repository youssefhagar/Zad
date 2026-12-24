import 'package:flutter/material.dart';

/// Arabic-first inline translations: `context.tr('عربي', 'English')`.
/// ARB/gen-l10n was not used: see docs/KNOWN_LIMITATIONS.md.
extension ZTr on BuildContext {
  bool get isAr => Localizations.localeOf(this).languageCode == 'ar';
  String tr(String ar, String en) => isAr ? ar : en;
}

const _hijriMonthsAr = [
  'محرم',
  'صفر',
  'ربيع الأول',
  'ربيع الآخر',
  'جمادى الأولى',
  'جمادى الآخرة',
  'رجب',
  'شعبان',
  'رمضان',
  'شوال',
  'ذو القعدة',
  'ذو الحجة',
];
const _hijriMonthsEn = [
  'Muharram',
  'Safar',
  "Rabi' al-awwal",
  "Rabi' al-thani",
  'Jumada al-ula',
  'Jumada al-akhira',
  'Rajab',
  "Sha'ban",
  'Ramadan',
  'Shawwal',
  "Dhul Qa'dah",
  'Dhul Hijjah',
];
const _gregMonthsAr = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];
const _gregMonthsEn = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
const _weekdaysAr = [
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];
const _weekdaysEn = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

class Fmt {
  const Fmt(this.ar, {this.arabicDigits = true, this.use24h = false});
  final bool ar;
  final bool arabicDigits;
  final bool use24h;

  String digits(Object n) {
    final s = n.toString();
    if (!(ar && arabicDigits)) return s;
    return s.replaceAllMapped(
      RegExp('[0-9]'),
      (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m[0]!)],
    );
  }

  String hijriMonth(int m) => (ar ? _hijriMonthsAr : _hijriMonthsEn)[m - 1];
  String gregMonth(int m) => (ar ? _gregMonthsAr : _gregMonthsEn)[m - 1];
  String weekday(int w) => (ar ? _weekdaysAr : _weekdaysEn)[w - 1];

  String hijri(int y, int m, int d) =>
      '${digits(d)} ${hijriMonth(m)} ${digits(y)}${ar ? ' هـ' : ' AH'}';
  String gregorian(DateTime d) =>
      '${digits(d.day)} ${gregMonth(d.month)} ${digits(d.year)}';
  String longDate(DateTime d) => '${weekday(d.weekday)}، ${gregorian(d)}';

  String time(DateTime t) {
    if (use24h) {
      return digits(
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}',
      );
    }
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final suffix = t.hour < 12 ? (ar ? 'ص' : 'AM') : (ar ? 'م' : 'PM');
    return '${digits(h)}:${digits(t.minute.toString().padLeft(2, '0'))} $suffix';
  }

  String duration(Duration d) {
    final h = d.inHours, m = d.inMinutes % 60, s = d.inSeconds % 60;
    String two(int n) => digits(n.toString().padLeft(2, '0'));
    return '${two(h)}:${two(m)}:${two(s)}';
  }
}
