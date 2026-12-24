# Build and run

Requirements: Flutter stable with Dart ≥ 3.12 (developed against Flutter 3.50), Android SDK, JDK 17.

```bash
flutter pub get
flutter analyze
flutter test
cd packages/zad_core && dart pub get && dart test && cd ../..
flutter run                      # device or emulator
flutter build apk --debug
```
compileSdk is 37 (needs Android SDK Platform 37 installed). Android Gradle files use AGP 9.3.1, Kotlin 2.4.20 and Gradle 9.5.0, copied from the Flutter 3.50 template. `flutter` creates `local.properties` and the Gradle wrapper jar. If the Gradle wrapper scripts (`gradlew`) are missing, run `flutter create --platforms=android .` once (it keeps existing files). `pubspec.lock` is not included (dependencies were never resolved here); commit it after your first `flutter pub get`.

Release signing: copy `android/key.properties.example` to `android/key.properties` and fill it in. Without it a release build is signed with the debug key and must not be published.

Prayer data comparison: `cd packages/zad_core && dart tool/compare_reference.dart test/prayer_reference.json test/qibla_reference.json`.
