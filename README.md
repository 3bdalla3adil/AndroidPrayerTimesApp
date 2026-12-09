# Salawat — Android & iOS

Salawat is an offline-first Muslim companion built primarily with **Flutter**. The maintained cross-platform application lives in [`flutter_app/`](flutter_app/README.md).

## Primary application

- Flutter/Dart application for Android and iOS
- Material experience on Android and Cupertino-oriented experience on iOS
- On-device prayer-time calculation and optional device location
- Offline Quran reader, reading-position persistence, and Daily Wird
- Prayer reminders, Qibla, compass, widgets, and platform integrations
- Automated Flutter analysis, tests, Android release APK, and unsigned iOS IPA builds

See [`flutter_app/README.md`](flutter_app/README.md) for setup and implementation details.

## Android architecture decision

The Flutter app is the **single product UI and application entry point** for future Android development. Android-specific capabilities should be implemented in the Flutter app's Android host layer (Kotlin/Java, platform channels, plugins, receivers, widgets, and native services) and exposed through small, documented interfaces to Dart.

The original root-level `app/` Android project is retained temporarily as a **legacy reference**, not as a second product to develop in parallel. Do not remove it until its unique functionality and data flows have been audited and either migrated or explicitly retired. See [`docs/architecture/flutter-primary-android.md`](docs/architecture/flutter-primary-android.md).

## Development

```bash
cd flutter_app
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

CI builds and validates the Android release APK and an unsigned iOS IPA. An unsigned IPA is not ready for ordinary device installation; iOS distribution requires signing and provisioning.
