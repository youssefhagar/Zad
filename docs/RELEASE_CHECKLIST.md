# Release checklist

- [ ] `flutter pub get`; commit `pubspec.lock`
- [ ] `flutter analyze` and `flutter test` green; `dart test` in zad_core green
- [ ] Fix any plugin API mismatches in `lib/core/platform/`
- [ ] Test on real devices: Android 8, 13, 14+; RTL; dark; TalkBack; large fonts
- [ ] Test notifications (permission denied/granted, reboot, DST change, Doze)
- [ ] Complete `RELIGIOUS_REVIEW_CHECKLIST.md`
- [ ] Confirm font and Quran-text license terms for distribution
- [ ] Create upload keystore; configure `android/key.properties`; never commit it
- [ ] `flutter build appbundle --release`; verify it is not debug-signed
- [ ] Publish `PRIVACY_POLICY.md` at a URL; Play Data Safety: no data collected
- [ ] Store listing, screenshots, content rating
