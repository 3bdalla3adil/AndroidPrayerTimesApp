# Architecture decision: Flutter is the primary Android application

**Status:** Accepted  
**Date:** 2026-12-08  
**Scope:** Android product architecture in this repository

## Decision

Use `flutter_app/` as the only actively developed product application for Android and iOS. Flutter owns product screens, navigation, shared business rules, Quran reading state, settings, and cross-platform application workflows.

Use the Android host project under `flutter_app/android/` for capabilities that require Android APIs. Prefer a small Kotlin implementation behind a MethodChannel, EventChannel, or maintained Flutter plugin when Dart cannot reliably provide the required platform behavior.

The original root-level `app/` Java/Android application is legacy reference code. It is not a second supported product and must not receive parallel feature development.

## Why

- One product UI and one source of truth reduce duplicated features and inconsistent behavior.
- Flutter already has the cross-platform feature set and automated analyze/test/build workflow.
- Native Android APIs remain available through the Flutter host layer, so adopting Flutter does not mean giving up native alarms, receivers, widgets, audio, or background execution.
- Retaining the old application temporarily avoids deleting behavior before feature parity has been demonstrated.

## Platform ownership

| Concern | Owner |
|---|---|
| Screens, navigation, shared state, Quran and Wird workflows | Flutter/Dart |
| Prayer calculation and shared product rules | Flutter/Dart, covered by unit tests |
| Android alarms, boot/time-change receivers, exact-alarm policy, notification channels, widgets and background execution | Kotlin Android host under `flutter_app/android/`, exposed through a narrow platform interface |
| iOS WidgetKit, watchOS and iOS notification integrations | Swift platform targets under `flutter_app/ios/` |
| Legacy Java application | Read-only reference until migration audit is complete |

## Legacy migration and retirement policy

Do **not** delete or disable the root-level `app/` project in this change. First inventory its unique capabilities and compare them against the Flutter application. Migrate only capabilities that are still required and are not already implemented in Flutter.

Migration order:

1. **Inventory:** enumerate legacy screens, services, receivers, alarms, storage/database usage, permissions, and external integrations.
2. **Parity matrix:** map each item to an existing Flutter/Dart implementation, an Android host implementation, or an explicit retirement decision.
3. **Port required platform behavior:** move only Android-specific capabilities into `flutter_app/android/`; do not port the old Java UI or create a second navigation stack.
4. **Validate:** add Dart unit/widget tests and Android host tests where practical; validate alarm scheduling, reboot recovery, timezone/date changes, notification permissions, widget refresh, and audio behavior on supported Android versions.
5. **Retire:** remove the root-level legacy application only in a separate reviewed change after every required capability is accounted for and the Flutter release build is verified.

## Guardrails

- New product features belong in `flutter_app/`, not root-level `app/`.
- Do not duplicate prayer calculations or Quran reading state between Dart and Java/Kotlin.
- Keep platform-channel contracts typed, minimal, documented, and tested.
- Keep Android-specific code limited to operating-system integration; avoid moving business logic into native code without a demonstrated platform need.
- Preserve the current CI separation: Flutter analysis/tests and Android release build remain the primary acceptance checks. Native host tests should be added when native code changes.
- Do not claim physical-device validation from CI or emulator/unit tests.

## Immediate audit checklist

- [ ] Compare legacy prayer calculation, adjustment, madhab, and high-latitude behavior with the Flutter prayer service.
- [ ] Compare legacy alarm scheduling and boot recovery with Flutter notification/reminder services and Android receivers.
- [ ] Check whether legacy Quran screens contain unique content, bookmarks, audio, or reading-progress behavior absent from Flutter.
- [ ] Identify legacy local database/preferences and decide whether any user data needs migration.
- [ ] Compare Qibla/compass and Hijri/calendar behavior.
- [ ] Review permissions and Android-version compatibility, especially notification and exact-alarm behavior.
- [ ] Record each item as **covered**, **migrate**, or **retire** before removing the legacy app.

## Initial source audit (2026-12-08)

This is a source-level comparison of the current integration branch. It is not a device-level parity certification.

| Legacy capability | Flutter/platform counterpart | Audit result |
|---|---|---|
| Prayer-time calculation engine, calculation method, madhab and adjustments | `prayer_service.dart`, `location_service.dart`, settings/storage services using `adhan_dart` | **Covered at product level.** Flutter supports selectable calculation settings and location-based coordinates. Keep the old Java engine only as a reference for regression cases; do not maintain two engines. Add explicit cross-check tests for calculation methods and high-latitude cases before deleting the Java implementation. |
| Prayer alarms, boot/package-replacement receiver, notification and Athan playback | `notification_service.dart`, `athan_reminder_service.dart`, `flutter_local_notifications`, plus Flutter Android host | **Covered by Flutter workflows, but native parity needs verification.** The legacy scheduler hard-codes Khartoum coordinates (15.6, 32.51) and the Egyptian method, and reschedules a next occurrence after a trigger. Flutter scheduling uses saved location/settings and schedules a multi-day window. Verify reboot/time-change rescheduling, Android 13+ notification permission, exact-alarm policy, Doze behavior, and sound completion on devices before retirement. |
| Quran list/reader and reading progress | Flutter Quran screens, reader, repository and `StorageService` | **Covered with a richer current workflow.** Flutter persists last page, last interacted ayah, marked ayah and bookmarks. No unique legacy Quran UI should be ported; inspect legacy content/assets and any external data source before removing old resources. |
| Qibla and compass | Flutter `qibla_screen.dart`, compass integration and location service | **Feature counterpart exists.** Compare calibration, sensor availability handling and direction accuracy on physical devices. |
| Hijri calendar and calendar views | Flutter calendar/Hijri screens and calendar dependencies | **Feature counterpart exists.** Verify date conversion and locale behavior, especially month-boundary differences, before retirement. |
| Legacy local storage/database | Flutter `SharedPreferencesAsync` storage service | **Not yet proven migrated.** No automatic migration of existing Java app preferences/database has been established. Determine whether existing installs contain user data worth preserving. |
| Android home-screen next-prayer widget | Kotlin `NextPrayerWidgetProvider.kt` under `flutter_app/android/`, driven by Flutter widget service | **Platform integration exists.** Test refresh/update behavior and persisted data after reboot, app update, and location/settings changes. |

### Legacy-only or uncertain items requiring disposition

- Legacy `DBConnect.java` is present. Its runtime use and whether it contains a live external integration must be traced before removing it.
- Legacy Hijri/calendar UI includes a custom calendar implementation. The Flutter equivalent exists, but exact feature parity and date semantics have not been demonstrated.
- Legacy manifest declares boot handling and a receiver. Flutter's plugin/host setup must be checked in the generated Android manifest and tested on supported Android versions; do not assume a Dart scheduled notification alone proves boot recovery.
- Legacy Athan playback uses a single bundled `azan.mp3`. Flutter has multiple sound assets and selection settings; confirm user-selected sounds and full playback behavior on Android.

### Retirement decision

**Do not delete the root `app/` module yet.** The product direction is settled (Flutter primary), but data migration, external integration tracing, boot/alarm behavior, and device-level widget/audio verification remain open. Once these are resolved, remove the old Java application in a separate PR and retain only any explicitly justified native Android host code under `flutter_app/android/`.
