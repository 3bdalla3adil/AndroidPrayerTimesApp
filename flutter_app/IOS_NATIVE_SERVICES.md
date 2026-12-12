# iOS Native Services Architecture

## Decision

Keep Flutter as the shared application UI and feature layer. Implement iOS system integrations in Swift behind small, versioned Flutter method channels. Android continues to use its existing native/plugin integrations.

This avoids maintaining a second full application while giving iOS first-class access to UserNotifications, CoreLocation, WidgetKit, and WatchConnectivity.

## Ownership boundaries

| Capability | iOS owner | Android owner |
| --- | --- | --- |
| Prayer calculation | Initially shared Dart engine; migrate to Adhan Swift only after parity fixtures pass | Existing Dart engine |
| Prayer and pre-prayer scheduling | Swift `UNUserNotificationCenter` scheduler | Existing Flutter notification plugin / Android notification APIs |
| Location permission and acquisition | Swift CoreLocation (next migration step) | Existing geolocator integration |
| Next-prayer widget | Existing Swift WidgetKit extension | Existing Android App Widget |
| Apple Watch | Swift WatchConnectivity bridge and watch app | Not applicable |
| Quran, memorization, bookmarks, settings UI | Flutter | Flutter |

## Notification migration (this change)

- iOS prayer reminders are scheduled and cancelled by `IOSPrayerNotificationScheduler`.
- Dart remains responsible for producing the canonical schedule and selected sound IDs.
- The channel passes absolute UTC epoch milliseconds; Swift converts each instant into a local calendar trigger. This avoids interpreting a device-local wall-clock value as UTC.
- The existing sound asset mapping is preserved. Custom sounds are bundled WAV clips shorter than Apple's 30-second limit.
- Pre-prayer reminders are silent and use a separate identifier namespace.
- The scheduler only handles prayer reminders. Other notification types and the Settings test notification retain their existing paths.
- During migration, cancellation also removes the previous plugin-generated numeric IDs to prevent duplicate reminders on upgraded installations.
- Android code paths are unchanged.

## Follow-up stages

1. Move foreground location acquisition and permission handling to CoreLocation behind the same platform boundary.
2. Keep Dart prayer calculations authoritative until shared fixtures prove that Adhan Swift matches every supported method, madhab, high-latitude rule, and adjustment. Then move iOS calculations to Swift.
3. Consolidate App Group schedule persistence and make WidgetKit and WatchConnectivity consume the same versioned schedule payload.
4. Add iOS integration tests for permission denial, timezone changes, rescheduling, upgrades, and notification delivery.

## Platform constraints

iOS local notification sounds must be shorter than 30 seconds. Native Swift does not bypass that platform restriction. Full-length Athan playback while the app is backgrounded is not promised by this architecture.
