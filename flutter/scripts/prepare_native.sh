#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

flutter create \
  --no-pub \
  --platforms=android,ios \
  --org=com.quransalawat \
  --project-name=quranmajeedflutter \
  .

python3 - <<'PY'
from pathlib import Path
import plistlib
import re

manifest_path = Path("android/app/src/main/AndroidManifest.xml")
if not manifest_path.exists():
    raise SystemExit(f"Flutter did not create {manifest_path}")

manifest = manifest_path.read_text()
permissions = [
    "android.permission.ACCESS_COARSE_LOCATION",
    "android.permission.ACCESS_FINE_LOCATION",
    "android.permission.POST_NOTIFICATIONS",
    "android.permission.RECEIVE_BOOT_COMPLETED",
    "android.permission.VIBRATE",
]
match = re.search(r"<manifest\b[^>]*>", manifest)
if match is None:
    raise SystemExit("Could not find the Android manifest root element.")
permission_xml = "".join(
    f'\n    <uses-permission android:name="{permission}" />'
    for permission in permissions
    if f'android:name="{permission}"' not in manifest
)
manifest = manifest[: match.end()] + permission_xml + manifest[match.end() :]
manifest = re.sub(
    r'android:label="[^"]+"',
    'android:label="Quran Majeed"',
    manifest,
    count=1,
)

receivers = """
        <receiver
            android:exported="false"
            android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver
            android:exported="false"
            android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED" />
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED" />
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON" />
            </intent-filter>
        </receiver>
"""
if "ScheduledNotificationReceiver" not in manifest:
    if "</application>" not in manifest:
        raise SystemExit("Could not find the Android application closing tag.")
    manifest = manifest.replace("</application>", receivers + "    </application>", 1)
manifest_path.write_text(manifest)

app_gradle_kts = Path("android/app/build.gradle.kts")
app_gradle = Path("android/app/build.gradle")
if app_gradle_kts.exists():
    gradle_path = app_gradle_kts
    gradle = gradle_path.read_text()
    gradle = gradle.replace(
        "compileSdk = flutter.compileSdkVersion",
        "compileSdk = 37",
    )
    if "isCoreLibraryDesugaringEnabled" not in gradle:
        if "compileOptions {" not in gradle:
            raise SystemExit("Could not find Kotlin compileOptions block.")
        gradle = gradle.replace(
            "compileOptions {",
            "compileOptions {\n        isCoreLibraryDesugaringEnabled = true",
            1,
        )
    if "coreLibraryDesugaring(" not in gradle:
        dependency = 'coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")'
        if "dependencies {" in gradle:
            gradle = gradle.replace(
                "dependencies {",
                f"dependencies {{\n    {dependency}",
                1,
            )
        else:
            gradle = gradle.rstrip() + f"\n\ndependencies {{\n    {dependency}\n}}\n"
else:
    if not app_gradle.exists():
        raise SystemExit("Could not find the Android app Gradle file.")
    gradle_path = app_gradle
    gradle = gradle_path.read_text()
    gradle = gradle.replace(
        "compileSdkVersion flutter.compileSdkVersion",
        "compileSdkVersion 37",
    ).replace("compileSdk flutter.compileSdkVersion", "compileSdk 37")
    if "coreLibraryDesugaringEnabled true" not in gradle:
        if "compileOptions {" not in gradle:
            raise SystemExit("Could not find Groovy compileOptions block.")
        gradle = gradle.replace(
            "compileOptions {",
            "compileOptions {\n        coreLibraryDesugaringEnabled true",
            1,
        )
    if "coreLibraryDesugaring " not in gradle:
        if "dependencies {" not in gradle:
            raise SystemExit("Could not find Groovy dependencies block.")
        gradle = gradle.replace(
            "dependencies {",
            "dependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'",
            1,
        )
gradle_path.write_text(gradle)

plist_path = Path("ios/Runner/Info.plist")
if not plist_path.exists():
    raise SystemExit(f"Flutter did not create {plist_path}")
with plist_path.open("rb") as file:
    plist = plistlib.load(file)
plist["CFBundleDisplayName"] = "Quran Majeed"
plist["NSLocationWhenInUseUsageDescription"] = (
    "Quran Majeed uses your location to calculate local prayer times and Qibla."
)
with plist_path.open("wb") as file:
    plistlib.dump(plist, file, fmt=plistlib.FMT_XML, sort_keys=False)

podfile = Path("ios/Podfile")
if podfile.exists():
    podfile_text = podfile.read_text()
    if re.search(r"^\s*platform :ios,", podfile_text, flags=re.MULTILINE):
        podfile_text = re.sub(
            r"^\s*#?\s*platform :ios,.*$",
            "platform :ios, '13.0'",
            podfile_text,
            count=1,
            flags=re.MULTILINE,
        )
    else:
        podfile_text = "platform :ios, '13.0'\n" + podfile_text
    podfile.write_text(podfile_text)
PY
