import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:zad_core/zad_core.dart';

void main() {
  // Reference values were generated with adhan-js 4.4.6 (see tool/compare_reference.dart).
  test(
    'matches the reference implementation for every method, madhab, place and date',
    () {
      final rows =
          jsonDecode(File('test/prayer_reference.json').readAsStringSync())
              as List;
      for (final r in rows) {
        final t = PrayerTimes.calculate(
          latitude: (r['lat'] as num).toDouble(),
          longitude: (r['lon'] as num).toDouble(),
          year: r['y'],
          month: r['m'],
          day: r['d'],
          settings: PrayerSettings(
            method: CalcMethod.values.byName(r['mk']),
            madhab: r['mad'] == 'hanafi' ? Madhab.hanafi : Madhab.shafi,
          ),
        );
        for (var i = 0; i < 6; i++) {
          final diff =
              (t.at(Prayer.values[i]).millisecondsSinceEpoch -
                      (r['t'][i] as num))
                  .abs();
          expect(
            diff,
            lessThan(1000),
            reason:
                '${r['pn']} ${r['mk']} ${r['mad']} ${r['y']}-${r['m']}-${r['d']} ${Prayer.values[i]}',
          );
        }
      }
    },
  );

  test(
    'Cairo 2026-12-09 Egyptian method: ordering and plausible local times (UTC+2)',
    () {
      final t = PrayerTimes.calculate(
        latitude: 30.0444,
        longitude: 31.2357,
        year: 2026,
        month: 12,
        day: 9,
      );
      final l = [
        for (final p in Prayer.values) t.at(p).add(const Duration(hours: 2)),
      ];
      for (var i = 1; i < l.length; i++) {
        expect(l[i].isAfter(l[i - 1]), isTrue);
      }
      expect(l[0].hour, 5); // Fajr before 06:00 in early December
      expect(l[4].hour, 16); // Maghrib around 16:45
    },
  );

  test('Hanafi Asr is later than Shafi Asr', () {
    PrayerTimes c(Madhab m) => PrayerTimes.calculate(
      latitude: 40.7128,
      longitude: -74.006,
      year: 2026,
      month: 6,
      day: 21,
      settings: PrayerSettings(madhab: m),
    );
    expect(c(Madhab.hanafi).asr.isAfter(c(Madhab.shafi).asr), isTrue);
  });

  test('manual adjustment shifts exactly by the requested minutes', () {
    PrayerTimes c(int m) => PrayerTimes.calculate(
      latitude: 30.0444,
      longitude: 31.2357,
      year: 2026,
      month: 12,
      day: 9,
      settings: PrayerSettings(adjustments: {Prayer.isha: m}),
    );
    expect(c(7).isha.difference(c(0).isha).inMinutes, 7);
    expect(c(7).fajr, c(0).fajr);
  });

  test('next prayer logic', () {
    final t = PrayerTimes.calculate(
      latitude: 30.0444,
      longitude: 31.2357,
      year: 2026,
      month: 12,
      day: 9,
    );
    expect(t.next(t.fajr.subtract(const Duration(minutes: 1))), Prayer.fajr);
    expect(t.next(t.dhuhr), Prayer.asr);
    expect(t.next(t.isha), isNull);
  });

  test('high-latitude summer night still gives ordered times (Oslo, June)', () {
    final t = PrayerTimes.calculate(
      latitude: 59.9139,
      longitude: 10.7522,
      year: 2026,
      month: 6,
      day: 21,
    );
    expect(t.fajr.isBefore(t.sunrise), isTrue);
    expect(t.isha.isAfter(t.maghrib), isTrue);
  });

  test('polar day throws a clear exception instead of inventing times', () {
    expect(
      () => PrayerTimes.calculate(
        latitude: 78.2,
        longitude: 15.6,
        year: 2026,
        month: 6,
        day: 21,
      ),
      throwsA(isA<PrayerCalculationException>()),
    );
  });

  test(
    'timezone/DST: UTC instants are independent of the device zone; DST day only changes the offset',
    () {
      final a = PrayerTimes.calculate(
        latitude: 51.5074,
        longitude: -0.1278,
        year: 2027,
        month: 3,
        day: 28,
      ); // UK DST starts
      final b = PrayerTimes.calculate(
        latitude: 51.5074,
        longitude: -0.1278,
        year: 2027,
        month: 3,
        day: 27,
      );
      expect((a.dhuhr.difference(b.dhuhr).inMinutes - 1440).abs(), lessThan(3));
    },
  );

  group('qibla', () {
    final rows =
        jsonDecode(File('test/qibla_reference.json').readAsStringSync())
            as List;
    test('matches reference for 9 cities', () {
      for (final r in rows) {
        expect(
          qiblaBearing(
            (r['la'] as num).toDouble(),
            (r['lo'] as num).toDouble(),
          ),
          closeTo((r['b'] as num).toDouble(), 1e-6),
        );
      }
    });
    test('Cairo is roughly south-east, New York roughly north-east', () {
      expect(qiblaBearing(30.0444, 31.2357), closeTo(136, 2));
      expect(qiblaBearing(40.7128, -74.006), closeTo(58.5, 1));
    });
  });
}
