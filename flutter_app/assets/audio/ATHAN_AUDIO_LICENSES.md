# Athan audio sources and licenses

The Flutter app bundles two distinct full-length Athan recordings. Both source recordings are released under CC0 1.0, so they can be reused and converted without attribution requirements. Attribution is retained here for traceability.

| App option | Bundled file | Source recording | Creator | License |
|---|---|---|---|---|
| Athan — Classic | `azan_classic.mp3` | [Beautiful adhan.ogg](https://commons.wikimedia.org/wiki/File:Beautiful_adhan.ogg) | Adam-synagda | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) |
| Athan — Traditional | `azan_traditional.mp3` | [Muslim calling to prayer.ogg](https://commons.wikimedia.org/wiki/File:Muslim_calling_to_prayer.ogg) | Aishatu98 | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) |

The source recordings are downloaded from Wikimedia Commons by `tool/fetch_athan_sounds.sh`. The script creates compact 28-second preview clips for notification use. Android bundles the full MP3s and their short variants. iOS bundles the full MP3s for in-app playback, plus short CAF clips shared by local notifications and AlarmKit. iOS does not guarantee automatic full-length playback while the app is locked.

The Classic and Traditional recordings are different CC0 source recordings; they are not copies renamed as regional muezzin recordings. The app does not attribute either one to a specific mosque or named muezzin.


## Salawat reminder notification audio

| App option | Generated file | Source | Permission |
|---|---|---|---|
| Salawat reminder | `salawat_notification.mp3` / `salawat_notification.caf` | [User-provided recording](https://www.ashefaa.com/jawal/ranat/saly-3ala-mo7amad.mp3) | Project owner confirmed permission to bundle and redistribute this recording in the app. |

The build preparation script downloads the supplied recording and creates a mono notification clip shorter than 30 seconds. Android uses the MP3 as a notification-channel sound; iOS uses the corresponding CAF file for local notifications.
