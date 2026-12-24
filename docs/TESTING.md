# Testing — honest status

| Suite | Count | Status |
|---|---|---|
| `packages/zad_core/test` (logic) fasting, prayer, quran_adhkar, data, planner | 24+10+14+10+11 = 69 | **Run, all pass** using a local stand-in for `package:test` (same `test/group/expect` API for the subset used). Not yet run with real `package:test`. |
| Prayer vs Adhan reference (792 rows × 6 times, 11 methods × 2 madhabs × 9 cities × 4 dates) | — | **Run**: 0 differences ≥ 1 s (max 857 ms: Adhan keeps milliseconds). Qibla max diff 5.7e-14°. |
| Hijri tabular formula vs Python `convertdate` 1990–2079 | — | **Run**: 0 mismatches. |
| `dart analyze` zad_core | — | Run: no issues. |
| `dart analyze` Flutter app | — | Run against real Flutter sources with plugin stubs: no issues. Not a substitute for `flutter analyze`. |
| `test/widget/app_test.dart` | 6 | **Written, not run.** |
| `integration_test/app_test.dart` | 1 | **Written, not run.** |
| `flutter build apk` | — | **Not run.** |

## Update 0.1.0+2 (after first CI run)
CI exposed problems my local checks could not see: `packages/zad_core/pubspec.yaml` still had the stale name `fasting_engine`; two tests used matchers that only existed in my local test stand-in (`throwsPrayer`, `lessThanOrEqual`) and now use the real `throwsA(isA<PrayerCalculationException>())` and `lessThanOrEqualTo`. The core tests were then analysed with `dart analyze` against the real `test_api`/`matcher` sources (no issues) and the logic was re-run on the stand-in (69/69). The real `dart test` runner has still **not** been executed by me.

## Update 0.1.0+4
- GitHub Actions (reported by the project owner, not run by me): the `zad_core` job passes with the real `dart pub get`, format check, `dart analyze` and `dart test`. The Flutter job previously failed at `flutter analyze` on lint infos, fixed in 0.1.0+3/+4.
- App analysis now runs against the real sources of all plugins (not stubs): no issues. A probe confirmed wrong plugin calls are detected.
- Widget tests: tab navigation uses the `NavigationDestination` widgets (not icons that can appear twice), and the Quran test asserts the loading state is absent before and after opening the tab. Still not executed by me.
