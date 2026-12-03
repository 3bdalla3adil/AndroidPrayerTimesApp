#!/usr/bin/env bash
set -euo pipefail

# Run this as one Bash process. android-emulator-runner executes each line
# in its script input separately, so compound shell logic belongs in a file.
WORKSPACE="${GITHUB_WORKSPACE:?GITHUB_WORKSPACE is not set}"
FLUTTER_APP_DIR="$WORKSPACE/flutter_app"
APK="$FLUTTER_APP_DIR/build/app/outputs/flutter-apk/app-release.apk"
PACKAGE="com.salawat_quran.salawat_quran"

echo "GitHub workspace: $WORKSPACE"
echo "Flutter app directory: $FLUTTER_APP_DIR"
echo "APK expected at: $APK"

if [[ ! -s "$APK" ]]; then
  echo "ERROR: Release APK is missing or empty."
  echo "Workspace contents:"
  ls -lah "$WORKSPACE" || true
  echo "Flutter build outputs:"
  find "$FLUTTER_APP_DIR/build" -maxdepth 6 -type f -name '*.apk' -print 2>/dev/null || true
  exit 1
fi

adb wait-for-device
adb shell 'while [ "$(getprop sys.boot_completed)" != "1" ]; do sleep 2; done'
adb shell settings put global window_animation_scale 0
adb shell settings put global transition_animation_scale 0
adb shell settings put global animator_duration_scale 0

adb install -r "$APK"
adb logcat -c
adb shell am force-stop "$PACKAGE"
adb shell monkey -p "$PACKAGE" -c android.intent.category.LAUNCHER 1

# Require both a resumed launcher activity and a live app process.
launched=false
for attempt in $(seq 1 90); do
  activity_state="$(adb shell dumpsys activity activities | tr -d '\r')"
  app_pid="$(adb shell pidof "$PACKAGE" 2>/dev/null || true)"
  if printf '%s\n' "$activity_state" | grep -E 'mResumedActivity|topResumedActivity' | grep -F "$PACKAGE" >/dev/null && [[ -n "$app_pid" ]]; then
    launched=true
    break
  fi
  sleep 1
done

if [[ "$launched" != true ]]; then
  echo "ERROR: App did not reach the foreground on Android 13."
  adb shell dumpsys activity activities || true
  adb shell pidof "$PACKAGE" || true
  adb logcat -d -t 6000 || true
  exit 1
fi

# The Google APIs emulator image runs Play Services and other background apps.
# On software-emulated GitHub runners those unrelated processes can report ANRs.
# Only treat diagnostics belonging to this app as a failure.
app_log="$(adb logcat -d -t 6000 --pid="$app_pid" 2>/dev/null || true)"
app_fatal_log="$(printf '%s\\n' "$app_log" | grep -E 'FATAL EXCEPTION|Fatal signal|ANR in ' || true)"
package_anr_log="$(adb logcat -d -t 6000 | grep -F "ANR in $PACKAGE" || true)"

if [[ -n "$app_fatal_log" || -n "$package_anr_log" ]]; then
  echo "ERROR: Salawat reported a fatal crash or ANR."
  [[ -z "$app_fatal_log" ]] || printf '%s\\n' "$app_fatal_log"
  [[ -z "$package_anr_log" ]] || printf '%s\\n' "$package_anr_log"
  printf '%s\\n' "$app_log"
  exit 1
fi

echo "PASS: Release APK installed, app process stayed alive, and launcher activity opened on Android 13 (API 33)."
echo "PASS: No fatal exception, signal, or ANR was reported for $PACKAGE."
