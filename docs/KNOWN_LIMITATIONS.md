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
