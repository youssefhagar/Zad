# Known limitations

- Never built or run on a device; plugin adapters unverified (see README). Expect first-build fixes.
- Deviations: no Riverpod/GoRouter/Drift/ARB/Workmanager; deprecated `material.dart` import (see ARCHITECTURE).
- Reminders cover 14 days ahead; open the app to extend. Aggressive battery savers may delay or drop notifications.
- Hijri dates are tabular estimates (not Umm al-Qura); the day rolls at midnight, not Maghrib.
- Prayer times: no polar-region fallback (error shown); MoonsightingCommittee method not ported.
- Adhkar: only a small verified set; entering/leaving home and daily categories are empty.
- No translations, tafsir, audio or Quran page images. Built-in city list is approximate.
- Qibla heading is magnetic (no declination correction).
- Backup/restore uses the clipboard.
- No database migrations yet (key-value JSON).
- Arabic text rendering with the bundled fonts has not been visually checked.
- Accessibility (TalkBack, large text) is designed for but untested.
- `flutter_compass` 0.8.1 is old (last release 2024) and its Android `build.gradle` uses legacy settings (`lintOptions`, a `gradle:4.1.1` buildscript classpath). geolocator_android uses the same legacy pattern and supports AGP 9, so it is expected to build, but this is unverified. If the Android build fails inside `:flutter_compass`, vendor the plugin under `packages/` with a modernised `build.gradle`, or replace it with a sensors-based heading computed in Dart.
- `android.newDsl=false` and `android.builtInKotlin=false` are copied from Flutter 3.50's app template.
