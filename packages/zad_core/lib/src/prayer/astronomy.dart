// Port of the solar-position and hour-angle routines of Adhan (batoulapps/adhan-js,
// MIT, (c) 2016 Batoul Apps), which follow Jean Meeus, "Astronomical Algorithms".
// See licenses/adhan-MIT.txt.
import 'dart:math' as math;

double rad(double d) => d * math.pi / 180.0;
double deg(double r) => r * 180.0 / math.pi;
double normalizeToScale(double n, double max) =>
    n - max * (n / max).floorToDouble();
double unwind(double a) => normalizeToScale(a, 360.0);
double quadrantShift(double a) =>
    (a >= -180 && a <= 180) ? a : a - 360 * (a / 360).roundToDouble();

double julianDay(int year, int month, int day) {
  final y = (month > 2 ? year : year - 1);
  final m = (month > 2 ? month : month + 12);
  final a = (y / 100).truncate();
  final b = (2 - a + (a / 4).truncate());
  final i0 = (365.25 * (y + 4716)).truncate();
  final i1 = (30.6001 * (m + 1)).truncate();
  return i0 + i1 + day + b - 1524.5;
}

double _interp(double y2, double y1, double y3, double n) {
  final a = y2 - y1, b = y3 - y2, c = b - a;
  return y2 + n / 2 * (a + b + n * c);
}

double _interpAngles(double y2, double y1, double y3, double n) {
  final a = unwind(y2 - y1), b = unwind(y3 - y2), c = b - a;
  return y2 + n / 2 * (a + b + n * c);
}

class SolarCoordinates {
  SolarCoordinates(double jd) {
    final t = (jd - 2451545.0) / 36525;
    final l0 = unwind(280.4664567 + 36000.76983 * t + 0.0003032 * t * t);
    final lp = unwind(218.3165 + 481267.8813 * t);
    final omega = unwind(
      125.04452 - 1934.136261 * t + 0.0020708 * t * t + t * t * t / 450000,
    );
    final m = unwind(357.52911 + 35999.05029 * t - 0.0001537 * t * t);
    final mr = rad(m);
    final center =
        (1.914602 - 0.004817 * t - 0.000014 * t * t) * math.sin(mr) +
        (0.019993 - 0.000101 * t) * math.sin(2 * mr) +
        0.000289 * math.sin(3 * mr);
    final om2 = 125.04 - 1934.136 * t;
    final lambda = rad(
      unwind(l0 + center - 0.00569 - 0.00478 * math.sin(rad(om2))),
    );
    final jd2 = t * 36525 + 2451545.0;
    final theta0 = unwind(
      280.46061837 +
          360.98564736629 * (jd2 - 2451545) +
          0.000387933 * t * t -
          t * t * t / 38710000,
    );
    final dPsi =
        -17.2 / 3600 * math.sin(rad(omega)) -
        1.32 / 3600 * math.sin(2 * rad(l0)) -
        0.23 / 3600 * math.sin(2 * rad(lp)) +
        0.21 / 3600 * math.sin(2 * rad(omega));
    final dEps =
        9.2 / 3600 * math.cos(rad(omega)) +
        0.57 / 3600 * math.cos(2 * rad(l0)) +
        0.1 / 3600 * math.cos(2 * rad(lp)) -
        0.09 / 3600 * math.cos(2 * rad(omega));
    final eps0 =
        23.439291 -
        0.013004167 * t -
        0.0000001639 * t * t +
        0.0000005036 * t * t * t;
    final epsApp = rad(eps0 + 0.00256 * math.cos(rad(om2)));
    declination = deg(math.asin(math.sin(epsApp) * math.sin(lambda)));
    rightAscension = unwind(
      deg(math.atan2(math.cos(epsApp) * math.sin(lambda), math.cos(lambda))),
    );
    apparentSiderealTime =
        theta0 + dPsi * 3600 * math.cos(rad(eps0 + dEps)) / 3600;
  }
  late final double declination, rightAscension, apparentSiderealTime;
}

/// Sun events for one calendar day at one place. Times are hours of UTC day
/// (may fall outside 0..24 for far-east/west longitudes).
class SolarTime {
  SolarTime(int year, int month, int day, this.latitude, this.longitude) {
    final jd = julianDay(year, month, day);
    solar = SolarCoordinates(jd);
    prev = SolarCoordinates(jd - 1);
    next = SolarCoordinates(jd + 1);
    final lw = -longitude;
    var m0 = normalizeToScale(
      (solar.rightAscension + lw - solar.apparentSiderealTime) / 360,
      1,
    );
    final expected = normalizeToScale((12.0 - longitude / 15.0) / 24.0, 1);
    if (m0 - expected > 0.5) {
      m0 -= 1.0;
    } else if (expected - m0 > 0.5) {
      m0 += 1.0;
    }
    approxTransit = m0;
    final theta = unwind(solar.apparentSiderealTime + 360.985647 * m0);
    final a = unwind(
      _interpAngles(
        solar.rightAscension,
        prev.rightAscension,
        next.rightAscension,
        m0,
      ),
    );
    final h = quadrantShift(theta - lw - a);
    transit = (m0 + h / -360) * 24;
    sunrise = hourAngle(-50.0 / 60.0, false);
    sunset = hourAngle(-50.0 / 60.0, true);
  }

  final double latitude, longitude;
  late final SolarCoordinates solar, prev, next;
  late final double approxTransit, transit, sunrise, sunset;

  /// NaN when the sun never reaches [angle] on this day.
  double hourAngle(double angle, bool afterTransit) {
    final lw = -longitude;
    final t1 =
        math.sin(rad(angle)) -
        math.sin(rad(latitude)) * math.sin(rad(solar.declination));
    final t2 = math.cos(rad(latitude)) * math.cos(rad(solar.declination));
    final h0 = deg(math.acos(t1 / t2));
    final m = afterTransit
        ? approxTransit + h0 / 360
        : approxTransit - h0 / 360;
    final theta = unwind(solar.apparentSiderealTime + 360.985647 * m);
    final a = unwind(
      _interpAngles(
        solar.rightAscension,
        prev.rightAscension,
        next.rightAscension,
        m,
      ),
    );
    final delta = _interp(
      solar.declination,
      prev.declination,
      next.declination,
      m,
    );
    final hh = theta - lw - a;
    final alt = deg(
      math.asin(
        math.sin(rad(latitude)) * math.sin(rad(delta)) +
            math.cos(rad(latitude)) * math.cos(rad(delta)) * math.cos(rad(hh)),
      ),
    );
    final dm =
        (alt - angle) /
        (360 *
            math.cos(rad(delta)) *
            math.cos(rad(latitude)) *
            math.sin(rad(hh)));
    return (m + dm) * 24;
  }

  double afternoon(double shadowLength) {
    final tangent = (latitude - solar.declination).abs();
    final inverse = shadowLength + math.tan(rad(tangent));
    return hourAngle(deg(math.atan(1.0 / inverse)), true);
  }
}
