# Athan audio sources and licenses

The Flutter app bundles three distinct full-length Athan recordings. Two source recordings are released under CC0 1.0. The additional Calm recording is released under CC BY-SA 4.0 and is attributed below.

| App option | Bundled file | Source recording | Creator | License |
|---|---|---|---|---|
| Athan — Classic | `azan_classic.mp3` | [Beautiful adhan.ogg](https://commons.wikimedia.org/wiki/File:Beautiful_adhan.ogg) | Adam-synagda | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) |
| Athan — Traditional | `azan_traditional.mp3` | [Muslim calling to prayer.ogg](https://commons.wikimedia.org/wiki/File:Muslim_calling_to_prayer.ogg) | Aishatu98 | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) |
| Athan — Calm | `azan_calm.mp3` | [Azan.ogg](https://commons.wikimedia.org/wiki/File:Azan.ogg) | Andrewler | [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) |

The source recordings are downloaded from Wikimedia Commons by `tool/fetch_athan_sounds.sh`. The script creates compact 28-second preview clips for notification use. Android bundles the full MP3s and their short variants. iOS bundles the full MP3s for in-app playback, plus short CAF clips shared by local notifications and AlarmKit. iOS does not guarantee automatic full-length playback while the app is locked.

The Classic and Traditional recordings are different CC0 source recordings; they are not copies renamed as regional muezzin recordings. The Calm option is an additional recording by Andrewler. The app does not attribute any recording to a specific mosque or named muezzin unless the source explicitly does so.\n\nThe Calm recording is converted from Ogg Vorbis to mono MP3 and a 28-second MP3/CAF notification clip. These adapted audio files are distributed under CC BY-SA 4.0; attribution is retained in this file and the license link above.


## Salawat reminder notification audio

| App option | Generated file | Source | Permission |
|---|---|---|---|
| Salawat reminder | `salawat_notification.mp3` / `salawat_notification.caf` | [User-provided recording](https://www.ashefaa.com/jawal/ranat/saly-3ala-mo7amad.mp3) | Project owner confirmed permission to bundle and redistribute this recording in the app. |

The build preparation script downloads the supplied recording and creates a mono notification clip shorter than 30 seconds. Android uses the MP3 as a notification-channel sound; iOS uses the corresponding CAF file for local notifications.
