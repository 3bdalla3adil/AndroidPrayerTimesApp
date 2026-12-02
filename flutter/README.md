# Quran Majeed Flutter

This is a separate Flutter implementation of the Quran and prayer companion.
The existing Expo app remains in `artifacts/quran-majeed`.

## Features

- Offline Quran browsing and reading with Arabic text and Saheeh International English translation.
- Search surahs, save bookmarks, adjust Arabic text size, and persist reading progress on-device.
- Read by Madani Mushaf page with page navigation, bookmarks, and streamed Alafasy recitation.
- Calculate local prayer times and Qibla direction from device location.
- Choose Qatar, Muslim World League, Egyptian, or Umm al-Qura calculation methods.
- Schedule sound-enabled local prayer reminders for the next seven days; reminders refresh when the app returns to the foreground.
- Browse a month of prayer times and use a compass sensor when the device supports it.

Quran text and translation are bundled in `assets/quran.json`, so reading does not
require an account or network connection. Location, reading progress, bookmarks,
and settings stay on the device.

## Local development

Install Flutter stable 3.44 or newer, then run:

```sh
bash scripts/prepare_native.sh
flutter pub get
flutter run
```

`scripts/prepare_native.sh` performs the platform scaffolding and adds the
location and notification configuration used by CI. It can also be run locally
from this directory after installing Flutter.

Prayer alerts use the device's notification sound. A full-length Athan recording
is not bundled; Quran recitation audio is streamed separately in the Mushaf reader.

## GitHub Actions

`.github/workflows/ci.yaml` tests the Flutter source, builds a release APK on
Linux, and builds an **unsigned iOS Xcode archive** on macOS. The archive is
uploaded as a workflow artifact under `build/ios/archive/`.

Because the iOS build is unsigned, it is not a device-installable IPA. Apple
distribution signing (certificate and provisioning profile) must be added to
GitHub Actions before a signed IPA can be exported.

## Attribution

- Quran Arabic text: Tanzil Project, CC BY 3.0. See `licenses/TANZIL.txt` and
  [tanzil.net](https://tanzil.net/).
- English translation and source package notice: Saheeh International,
  distributed with the `quran` package under MIT. See
  `licenses/quran-package-MIT.txt`.
- Madani 604-page verse boundaries: AlQuran Cloud Quran API metadata. The
  original Tanzil Arabic text remains unchanged.