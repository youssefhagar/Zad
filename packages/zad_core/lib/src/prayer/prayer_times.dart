import 'dart:math' as math;

import 'astronomy.dart';

enum Prayer { fajr, sunrise, dhuhr, asr, maghrib, isha }

enum Madhab { shafi, hanafi }

enum HighLatitudeRule { middleOfTheNight, seventhOfTheNight, twilightAngle }

enum CalcMethod {
  muslimWorldLeague,
  egyptian,
  karachi,
  ummAlQura,
  dubai,
  northAmerica,
  kuwait,
  qatar,
  singapore,
  tehran,
  turkey,
}

class MethodSpec {
  const MethodSpec(
    this.fajr,
    this.isha, {
    this.ishaInterval = 0,
    this.maghribAngle = 0,
    this.adj = const {},
    this.roundUp = false,
  });
  final double fajr, isha;
  final int ishaInterval;
  final double maghribAngle;
  final Map<Prayer, int> adj;
  final bool roundUp;
}

/// Angles and built-in minute offsets as published by Adhan (see METHODS.md there).
const methodSpecs = <CalcMethod, MethodSpec>{
  CalcMethod.muslimWorldLeague: MethodSpec(18, 17, adj: {Prayer.dhuhr: 1}),
  CalcMethod.egyptian: MethodSpec(19.5, 17.5, adj: {Prayer.dhuhr: 1}),
  CalcMethod.karachi: MethodSpec(18, 18, adj: {Prayer.dhuhr: 1}),
  CalcMethod.ummAlQura: MethodSpec(18.5, 0, ishaInterval: 90),
  CalcMethod.dubai: MethodSpec(
    18.2,
    18.2,
    adj: {
      Prayer.sunrise: -3,
      Prayer.dhuhr: 3,
      Prayer.asr: 3,
      Prayer.maghrib: 3,
    },
  ),
  CalcMethod.northAmerica: MethodSpec(15, 15, adj: {Prayer.dhuhr: 1}),
  CalcMethod.kuwait: MethodSpec(18, 17.5),
  CalcMethod.qatar: MethodSpec(18, 0, ishaInterval: 90),
  CalcMethod.singapore: MethodSpec(
    20,
    18,
    adj: {Prayer.dhuhr: 1},
    roundUp: true,
  ),
  CalcMethod.tehran: MethodSpec(17.7, 14, maghribAngle: 4.5),
  CalcMethod.turkey: MethodSpec(
    18,
    17,
    adj: {
      Prayer.sunrise: -7,
      Prayer.dhuhr: 5,
      Prayer.asr: 4,
      Prayer.maghrib: 7,
    },
  ),
};

class PrayerSettings {
  const PrayerSettings({
    this.method = CalcMethod.egyptian,
    this.madhab = Madhab.shafi,
    this.highLatitudeRule,
    this.adjustments = const {},
  });
  final CalcMethod method;
  final Madhab madhab;

  /// null = recommended rule for the latitude (seventh of night above 48°).
  final HighLatitudeRule? highLatitudeRule;

  /// User offsets in minutes, added to the method's own offsets.
  final Map<Prayer, int> adjustments;
}

/// One day of calculated times. All values are UTC instants; convert to the
/// place's local zone for display. These are calculations, not an official
/// timetable.
class PrayerTimes {
  PrayerTimes._(
    this.fajr,
    this.sunrise,
    this.dhuhr,
    this.asr,
    this.maghrib,
    this.isha,
  );

  final DateTime fajr, sunrise, dhuhr, asr, maghrib, isha;

  DateTime at(Prayer p) => switch (p) {
        Prayer.fajr => fajr,
        Prayer.sunrise => sunrise,
        Prayer.dhuhr => dhuhr,
        Prayer.asr => asr,
        Prayer.maghrib => maghrib,
        Prayer.isha => isha,
      };

  /// First prayer strictly after [now], or null when [now] is past Isha.
  Prayer? next(DateTime now) {
    for (final p in Prayer.values) {
      if (at(p).isAfter(now)) return p;
    }
    return null;
  }

  /// Computes times for the calendar date [year]-[month]-[day] at the place.
  /// Throws [PrayerCalculationException] when the sun events do not exist
  /// (polar regions); no polar fallback is implemented.
  static PrayerTimes calculate({
    required double latitude,
    required double longitude,
    required int year,
    required int month,
    required int day,
    PrayerSettings settings = const PrayerSettings(),
  }) {
    final spec = methodSpecs[settings.method]!;
    final solar = SolarTime(year, month, day, latitude, longitude);
    DateTime utc(double hours, int y, int m, int d) {
      if (hours.isNaN || hours.isInfinite) {
        throw const PrayerCalculationException();
      }
      final h = hours.floor();
      final mi = ((hours - h) * 60).floor();
      final s = ((hours - (h + mi / 60)) * 3600).floor();
      return DateTime.utc(y, m, d, h, mi, s);
    }

    final tomorrowDate = DateTime.utc(year, month, day + 1);
    final tomorrow = SolarTime(
      tomorrowDate.year,
      tomorrowDate.month,
      tomorrowDate.day,
      latitude,
      longitude,
    );
    final dhuhr = utc(solar.transit, year, month, day);
    final sunrise = utc(solar.sunrise, year, month, day);
    final sunset = utc(solar.sunset, year, month, day);
    final asr = utc(
      solar.afternoon(settings.madhab == Madhab.hanafi ? 2 : 1),
      year,
      month,
      day,
    );
    final tomorrowSunrise = utc(
      tomorrow.sunrise,
      tomorrowDate.year,
      tomorrowDate.month,
      tomorrowDate.day,
    );
    final night = tomorrowSunrise.difference(sunset).inMilliseconds / 1000;

    final rule = settings.highLatitudeRule ??
        (latitude > 48
            ? HighLatitudeRule.seventhOfTheNight
            : HighLatitudeRule.middleOfTheNight);
    final (fPortion, iPortion) = switch (rule) {
      HighLatitudeRule.middleOfTheNight => (1 / 2, 1 / 2),
      HighLatitudeRule.seventhOfTheNight => (1 / 7, 1 / 7),
      HighLatitudeRule.twilightAngle => (spec.fajr / 60, spec.isha / 60),
    };

    DateTime addSec(DateTime d, num s) =>
        d.add(Duration(milliseconds: (s * 1000).round()));

    DateTime? fajrRaw;
    try {
      fajrRaw = utc(solar.hourAngle(-spec.fajr, false), year, month, day);
    } on PrayerCalculationException {
      fajrRaw = null;
    }
    final safeFajr = addSec(sunrise, -(fPortion * night));
    final fajr =
        (fajrRaw == null || safeFajr.isAfter(fajrRaw)) ? safeFajr : fajrRaw;

    DateTime isha;
    if (spec.ishaInterval > 0) {
      isha = sunset.add(Duration(minutes: spec.ishaInterval));
    } else {
      DateTime? raw;
      try {
        raw = utc(solar.hourAngle(-spec.isha, true), year, month, day);
      } on PrayerCalculationException {
        raw = null;
      }
      final safe = addSec(sunset, iPortion * night);
      isha = (raw == null || safe.isBefore(raw)) ? safe : raw;
    }

    var maghrib = sunset;
    if (spec.maghribAngle > 0) {
      final angleBased = utc(
        solar.hourAngle(-spec.maghribAngle, true),
        year,
        month,
        day,
      );
      if (sunset.isBefore(angleBased) && isha.isAfter(angleBased)) {
        maghrib = angleBased;
      }
    }

    int adj(Prayer p) => (settings.adjustments[p] ?? 0) + (spec.adj[p] ?? 0);
    DateTime fin(DateTime d, int minutes) {
      final t = d.add(Duration(minutes: minutes));
      final sec = t.second;
      final off = spec.roundUp ? 60 - sec : (sec >= 30 ? 60 - sec : -sec);
      return t.add(
        Duration(
          seconds: off,
          milliseconds: -t.millisecond,
          microseconds: -t.microsecond,
        ),
      );
    }

    return PrayerTimes._(
      fin(fajr, adj(Prayer.fajr)),
      fin(sunrise, adj(Prayer.sunrise)),
      fin(dhuhr, adj(Prayer.dhuhr)),
      fin(asr, adj(Prayer.asr)),
      fin(maghrib, adj(Prayer.maghrib)),
      fin(isha, adj(Prayer.isha)),
    );
  }
}

class PrayerCalculationException implements Exception {
  const PrayerCalculationException();
  @override
  String toString() =>
      'Prayer times cannot be calculated for this place and date (polar day/night).';
}

/// Initial great-circle bearing from the user to the Kaaba, degrees clockwise
/// from true north. Formula and Kaaba coordinates as in Adhan.
double qiblaBearing(double latitude, double longitude) {
  const makkahLat = 21.4225241, makkahLon = 39.8261818;
  final dl = rad(makkahLon) - rad(longitude);
  final t1 = math.sin(dl);
  final t2 = math.cos(rad(latitude)) * math.tan(rad(makkahLat));
  final t3 = math.sin(rad(latitude)) * math.cos(dl);
  return unwind(deg(math.atan2(t1, t2 - t3)));
}
