# ZAD (زاد)

رفيقك في يومك.. وذاكرتك للخير — *Your companion through the day, and your reminder of good.*

An offline-first, Arabic-first Islamic companion for Android, built with Flutter (Material 3, RTL).
No accounts, no ads, no analytics, no backend. Location is used on the device only and is never sent anywhere.

## Status — read this first

This source tree was written in an environment **without the Flutter SDK, the Android SDK or access to pub.dev**.
Therefore:

- **Never built:** no APK/AAB was produced. `flutter pub get`, `flutter analyze`, `flutter test`, `flutter build` have **not** been run.
- **Verified by real runs:** the pure-Dart engine `packages/zad_core` (prayer times, Qibla, Hijri, fasting, Quran data, adhkar, storage, notification planner): analysed with `dart analyze` and its tests were run (69 tests, all passing, on a small local test shim instead of `package:test`). Prayer times were compared with the reference library Adhan (792 rows, 0 differences ≥ 1 s).
- **Partly verified:** the Flutter app code under `lib/` was analysed with `dart analyze` against the real Flutter 3.50 framework sources, but with hand-written stubs for the plugins (shared_preferences, timezone, geolocator, flutter_compass, flutter_local_notifications). The adapters in `lib/core/platform/` are **unverified against the real packages**.
- **Written, not run:** widget tests (`test/widget`) and the integration test (`integration_test`).
- **Religious content has not been reviewed by a scholar.** See `docs/RELIGIOUS_REVIEW_CHECKLIST.md`.

Expect to fix small compile or API issues on the first real `flutter pub get && flutter analyze`.

## Quick start

```bash
flutter pub get
flutter analyze
flutter test
(cd packages/zad_core && dart test)
flutter run
```

See `docs/BUILD_AND_RUN.md`.

## Documentation
`docs/ARCHITECTURE.md`, `FEATURES.md`, `DATA_SOURCES.md`, `RELIGIOUS_CONTENT_POLICY.md`, `RELIGIOUS_REVIEW_CHECKLIST.md`, `BUILD_AND_RUN.md`, `TESTING.md`, `ANDROID_PERMISSIONS.md`, `KNOWN_LIMITATIONS.md`, `RELEASE_CHECKLIST.md`, `PRIVACY_POLICY.md`, and `CHANGELOG.md`.
