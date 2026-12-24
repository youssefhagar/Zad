import 'package:zad_core/zad_core.dart';
import 'package:test/test.dart';

DateTime d(int y, int m, int day) => DateTime.utc(y, m, day);

void main() {
  const engine = FastingCalendarEngine();

  // Expected dates were produced with the Python `convertdate` library.
  group('Hijri conversion', () {
    final cases = {
      d(2024, 7, 7): const HijriDate(1445, 12, 30), // leap year
      d(2024, 7, 8): const HijriDate(1446, 1, 1),
      d(2026, 6, 17): const HijriDate(1448, 1, 1),
      d(2026, 12, 8): const HijriDate(1448, 6, 27),
      d(2027, 2, 8): const HijriDate(1448, 9, 1),
    };
    cases.forEach((g, h) {
      test('$g is $h', () => expect(HijriDate.fromGregorian(g), h));
    });

    test('local adjustment shifts the date', () {
      expect(
        HijriDate.fromGregorian(d(2026, 6, 17), adjustmentDays: -1),
        const HijriDate(1447, 12, 30),
      );
    });
  });

  group('prohibited days', () {
    final cases = {
      d(2027, 3, 10): Prohibition.eidAlFitr,
      d(2026, 5, 27): Prohibition.eidAlAdha,
      d(2026, 5, 30): Prohibition.tashreeq, // 13 Dhul Hijjah
    };
    cases.forEach((date, expected) {
      test('$date never reminds', () {
        final day = engine.evaluate(date);
        expect(day.prohibition, expected);
        expect(day.shouldRemindVoluntary, isFalse);
      });
    });

    test('13 Dhul Hijjah on a Thursday is still prohibited', () {
      final day = engine.evaluate(d(2027, 5, 20));
      expect(day.hijri, const HijriDate(1448, 12, 13));
      expect(day.occasions, isEmpty);
    });
  });

  group('occasions', () {
    test('Arafah', () {
      expect(
        engine.evaluate(d(2026, 5, 26)).occasions,
        contains(FastingOccasion.arafah),
      );
    });

    test('Tasua and Ashura', () {
      expect(
        engine.evaluate(d(2026, 6, 25)).occasions,
        containsAll([FastingOccasion.tasua, FastingOccasion.thursday]),
      );
      expect(
        engine.evaluate(d(2026, 6, 26)).occasions,
        contains(FastingOccasion.ashura),
      );
    });

    test('white day', () {
      expect(
        engine.evaluate(d(2027, 1, 24)).occasions,
        contains(FastingOccasion.whiteDay),
      ); // 15 Shaban
    });

    test('Shawwal six starts after Eid and stops when completed', () {
      expect(
        engine.evaluate(d(2027, 3, 11)).occasions,
        contains(FastingOccasion.shawwalSix),
      );
      const done = FastingCalendarEngine(
        FastingPreferences(shawwalDaysCompleted: 6),
      );
      expect(
        done.evaluate(d(2027, 3, 11)).occasions,
        isNot(contains(FastingOccasion.shawwalSix)),
      );
    });

    test('Ramadan has no voluntary labels', () {
      final day = engine.evaluate(d(2027, 2, 8)); // Monday, 1 Ramadan
      expect(day.occasions, {FastingOccasion.ramadan});
      expect(day.shouldRemindVoluntary, isFalse);
    });

    test('alternate days', () {
      final e = FastingCalendarEngine(
        FastingPreferences(
          mondays: false,
          thursdays: false,
          whiteDays: false,
          alternateDayStart: d(2026, 12, 8),
        ),
      );
      expect(e.upcoming(d(2026, 12, 8), days: 5).map((x) => x.date.day), [
        8,
        10,
        12,
      ]);
    });
  });

  group('Tashreeq and year boundaries', () {
    test('11, 12 and 13 Dhul Hijjah are all prohibited, 14 is not', () {
      // 10 Dhul Hijjah 1447 = 2026-05-27
      for (final (offset, expected) in [
        (0, Prohibition.eidAlAdha),
        (1, Prohibition.tashreeq),
        (2, Prohibition.tashreeq),
        (3, Prohibition.tashreeq),
        (4, null),
      ]) {
        final day = engine.evaluate(d(2026, 5, 27 + offset));
        expect(day.prohibition, expected);
        expect(
          day.shouldRemindVoluntary,
          expected == null && day.occasions.isNotEmpty,
        );
      }
    });

    test('white days do not include 13 Dhul Hijjah', () {
      final day = engine.evaluate(d(2026, 5, 30));
      expect(day.hijri.day, 13);
      expect(day.occasions, isNot(contains(FastingOccasion.whiteDay)));
    });

    test(
      'Eid al-Fitr stays prohibited even with Shawwal-six and Monday on',
      () {
        final day = engine.evaluate(d(2027, 3, 10));
        expect(day.occasions, isEmpty);
      },
    );

    test(
      'Hijri days advance by one and months have 29 or 30 days over 3 years',
      () {
        var prev = HijriDate.fromGregorian(d(2025, 12, 1));
        for (var i = 1; i < 1100; i++) {
          final cur = HijriDate.fromGregorian(d(2025, 12, 1 + i));
          final ok =
              (cur.month == prev.month &&
                  cur.day == prev.day + 1 &&
                  cur.year == prev.year) ||
              (cur.day == 1 &&
                  prev.day >= 29 &&
                  (cur.month == prev.month + 1 && cur.year == prev.year ||
                      prev.month == 12 &&
                          cur.month == 1 &&
                          cur.year == prev.year + 1));
          expect(ok, isTrue, reason: '$prev -> $cur');
          prev = cur;
        }
      },
    );

    test('Gregorian year boundary evaluates without error', () {
      expect(engine.evaluate(d(2026, 12, 31)).date, d(2026, 12, 31));
      expect(engine.evaluate(d(2027, 1, 1)).hijri.year, 1448);
    });

    test('timezone: time of day is ignored', () {
      expect(
        engine.evaluate(DateTime(2026, 5, 30, 23, 59)).prohibition,
        Prohibition.tashreeq,
      );
      expect(
        engine.evaluate(DateTime(2026, 5, 30, 0, 1)).prohibition,
        Prohibition.tashreeq,
      );
    });

    test(
      'manual adjustment can move Eid and its prohibition moves with it',
      () {
        const plus = FastingCalendarEngine(
          FastingPreferences(hijriAdjustmentDays: 1),
        );
        expect(plus.evaluate(d(2027, 3, 9)).prohibition, Prohibition.eidAlFitr);
        expect(engine.evaluate(d(2027, 3, 9)).prohibition, isNull);
      },
    );

    test('no reminder is ever produced for a prohibited day over 6 years', () {
      var day = d(2026, 1, 1);
      for (
        var i = 0;
        i < 365 * 6;
        i++, day = day.add(const Duration(days: 1))
      ) {
        final x = engine.evaluate(day);
        if (x.isProhibited) expect(x.shouldRemindVoluntary, isFalse);
      }
    });
  });
}
