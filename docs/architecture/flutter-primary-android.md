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
