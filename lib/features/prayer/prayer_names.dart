import 'package:flutter/material.dart';
import 'package:zad_core/zad_core.dart';

import '../../app/strings.dart';

String prayerName(BuildContext c, Prayer p) => switch (p) {
  Prayer.fajr => c.tr('الفجر', 'Fajr'),
  Prayer.sunrise => c.tr('الشروق', 'Sunrise'),
  Prayer.dhuhr => c.tr('الظهر', 'Dhuhr'),
  Prayer.asr => c.tr('العصر', 'Asr'),
  Prayer.maghrib => c.tr('المغرب', 'Maghrib'),
  Prayer.isha => c.tr('العشاء', 'Isha'),
};

String methodName(BuildContext c, CalcMethod m) => switch (m) {
  CalcMethod.muslimWorldLeague => c.tr(
    'رابطة العالم الإسلامي',
    'Muslim World League',
  ),
  CalcMethod.egyptian => c.tr(
    'الهيئة المصرية العامة للمساحة',
    'Egyptian General Authority of Survey',
  ),
  CalcMethod.karachi => c.tr(
    'جامعة العلوم الإسلامية بكراتشي',
    'University of Islamic Sciences, Karachi',
  ),
  CalcMethod.ummAlQura => c.tr('أم القرى', 'Umm al-Qura'),
  CalcMethod.dubai => c.tr('دبي', 'Dubai'),
  CalcMethod.northAmerica => c.tr(
    'أمريكا الشمالية (ISNA)',
    'North America (ISNA)',
  ),
  CalcMethod.kuwait => c.tr('الكويت', 'Kuwait'),
  CalcMethod.qatar => c.tr('قطر', 'Qatar'),
  CalcMethod.singapore => c.tr('سنغافورة', 'Singapore'),
  CalcMethod.tehran => c.tr(
    'معهد الجيوفيزياء، طهران',
    'Institute of Geophysics, Tehran',
  ),
  CalcMethod.turkey => c.tr('رئاسة الشؤون الدينية التركية', 'Diyanet, Turkey'),
};

String occasionTitle(BuildContext c, FastingOccasion o) => switch (o) {
  FastingOccasion.ramadan => c.tr('رمضان', 'Ramadan'),
  FastingOccasion.monday => c.tr('صيام الاثنين', 'Monday fast'),
  FastingOccasion.thursday => c.tr('صيام الخميس', 'Thursday fast'),
  FastingOccasion.whiteDay => c.tr('الأيام البيض', 'White Days'),
  FastingOccasion.chosenMonthlyDay => c.tr(
    'يوم اخترته للصيام',
    'Day you chose',
  ),
  FastingOccasion.alternateDay => c.tr(
    'صيام داود (جدولك)',
    "Dawud's fast (your schedule)",
  ),
  FastingOccasion.arafah => c.tr('يوم عرفة', 'Day of Arafah'),
  FastingOccasion.tasua => c.tr('تاسوعاء', "Tasu'a"),
  FastingOccasion.ashura => c.tr('عاشوراء', 'Ashura'),
  FastingOccasion.dhulHijjahFirstNine => c.tr(
    'من أيام ذي الحجة التسعة الأولى',
    'First nine days of Dhul Hijjah',
  ),
  FastingOccasion.shawwalSix => c.tr('ست من شوال', 'Six days of Shawwal'),
  FastingOccasion.shaban => c.tr(
    'التطوع في شعبان',
    "Voluntary fasting in Sha'ban",
  ),
};

String prohibitionText(BuildContext c, Prohibition p) => switch (p) {
  Prohibition.eidAlFitr => c.tr(
    'عيد الفطر: لا يُصام',
    'Eid al-Fitr: fasting is not permitted',
  ),
  Prohibition.eidAlAdha => c.tr(
    'عيد الأضحى: لا يُصام',
    'Eid al-Adha: fasting is not permitted',
  ),
  Prohibition.tashreeq => c.tr(
    'من أيام التشريق: لا يُصام تطوعًا',
    'Days of Tashreeq: no voluntary fasting',
  ),
};
