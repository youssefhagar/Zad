# Changelog

## 0.1.0+5
- Lint: `use_null_aware_elements` in `zad_widgets.dart`.
- Notification-plugin init failure no longer blocks app start.
- Widget tests made robust (tab taps by destination, specific loading-state assertions).
- CI: Flutter pinned to 3.50.4, Android platform 37 and NDK installed, debug APK uploaded with `actions/upload-artifact@v4`.

## 0.1.0+4
- Lint: braces added to all flow-control statements reported by flutter_lints; no behaviour change.

## 0.1.0+3
- Style: `dart format` applied with the package language version (3.12); formatting-only change.

## 0.1.0+2
- Fix: `zad_core` package name and test dependency (`test`, `lints` declared); root analysis excludes `packages/**` (analysed by its own CI job).
- Fix: replace test matchers that do not exist in `package:test`.
- Fix: bottom-navigation tabs are built lazily (Quran data no longer loads at start-up); widget-test harness loads the real bundled assets.
- Android: `compileSdk = 37` (required by flutter_local_notifications 23).

## 0.1.0+1 — unreleased
First complete source drop: prayer times, Qibla, fasting engine, Quran reader, adhkar, tasbeeh, Hijri calendar, worship tracker, notifications, settings (backup/restore/erase), Android project, tests, docs. Not yet built or released; see README "Status".
