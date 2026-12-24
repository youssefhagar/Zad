// Compares ZAD's Dart port with the reference outputs of Adhan (adhan-js 4.4.6).
// Usage: dart run tool/compare_reference.dart test/prayer_reference.json test/qibla_reference.json
import 'dart:convert';
import 'dart:io';

import 'package:zad_core/zad_core.dart';

void main(List<String> args) {
  final rows = jsonDecode(File(args[0]).readAsStringSync()) as List;
  var maxMs = 0, bad = 0;
  for (final r in rows) {
    final method = CalcMethod.values.byName(r['mk']);
    final t = PrayerTimes.calculate(
      latitude: (r['lat'] as num).toDouble(),
      longitude: (r['lon'] as num).toDouble(),
      year: r['y'],
      month: r['m'],
      day: r['d'],
      settings: PrayerSettings(
        method: method,
        madhab: r['mad'] == 'hanafi' ? Madhab.hanafi : Madhab.shafi,
      ),
    );
    final ref = (r['t'] as List).cast<num>();
    for (var i = 0; i < 6; i++) {
      final diff = (t.at(Prayer.values[i]).millisecondsSinceEpoch - ref[i])
          .abs()
          .toInt();
      if (diff > maxMs) maxMs = diff;
      if (diff >= 1000) {
        bad++;
        if (bad < 6) {
          print(
            'DIFF ${r['pn']} ${r['mk']} ${r['mad']} ${r['y']}-${r['m']}-${r['d']} ${Prayer.values[i]} $diff ms',
          );
        }
      }
    }
  }
  print(
    'prayer rows=${rows.length} values=${rows.length * 6} mismatches(>=1s)=$bad maxDiffMs=$maxMs',
  );
  final q = jsonDecode(File(args[1]).readAsStringSync()) as List;
  var qmax = 0.0;
  for (final r in q) {
    final d =
        (qiblaBearing(
                  (r['la'] as num).toDouble(),
                  (r['lo'] as num).toDouble(),
                ) -
                (r['b'] as num))
            .abs();
    if (d > qmax) qmax = d;
  }
  print('qibla rows=${q.length} maxDiffDeg=$qmax');
}
