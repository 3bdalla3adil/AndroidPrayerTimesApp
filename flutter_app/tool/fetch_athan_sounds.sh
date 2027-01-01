#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
AUDIO_DIR="$ROOT/assets/audio"
mkdir -p "$AUDIO_DIR"

if ! command -v ffmpeg >/dev/null 2>&1; then
  if [[ "$(uname -s)" == "Linux" ]]; then
    sudo apt-get update
    sudo apt-get install -y --no-install-recommends ffmpeg
  elif [[ "$(uname -s)" == "Darwin" ]]; then
    brew install ffmpeg
  else
    echo "ffmpeg is required to prepare Athan audio." >&2
    exit 1
  fi
fi

download_recording() {
  local name="$1"
  local url="$2"
  local out="$AUDIO_DIR/$name"
  if [[ -s "$out" ]]; then return; fi
  local source
  source="$(mktemp)"
  curl --fail --location --retry 5 --retry-delay 2 \
    --user-agent "SalawatQuran/1.0 (open-source prayer-time audio assets)" \
    "$url" -o "$source"
  ffmpeg -nostdin -hide_banner -loglevel error -y \
    -i "$source" -vn -ac 1 -ar 22050 -b:a 64k -codec:a libmp3lame "$out"
  test -s "$out"
  rm -f "$source"
}

# These are distinct recordings, not duplicated files with regional labels.
download_recording "azan_classic.mp3" \
  "https://upload.wikimedia.org/wikipedia/commons/b/b0/Beautiful_adhan.ogg"
download_recording "azan_traditional.mp3" \
  "https://upload.wikimedia.org/wikipedia/commons/a/a9/Muslim_calling_to_prayer.ogg"
download_recording "azan_calm.mp3" \\
  "https://upload.wikimedia.org/wikipedia/commons/8/86/Azan.ogg"

# Create compact 28-second variants for notification sounds. Full recordings
# remain available for Android alarm channels and in-app playback; iOS system alerts use short clips.
for name in azan_classic azan_traditional azan_calm; do
  input="$AUDIO_DIR/$name.mp3"
  brief="$AUDIO_DIR/${name}_brief.mp3"
  test -s "$input"
  if [[ ! -s "$brief" ]]; then
    ffmpeg -nostdin -hide_banner -loglevel error -y \
      -i "$input" -t 28 -vn -ac 1 -ar 22050 -b:a 48k -codec:a libmp3lame "$brief"
  fi
  test -s "$brief"
  duration="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$input")"
  awk -v duration="$duration" 'BEGIN { exit !(duration > 30) }' || {
    echo "Full Athan recording must exceed 30 seconds: $input ($duration s)" >&2
    exit 1
  }
  brief_duration="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$brief")"
  awk -v duration="$brief_duration" 'BEGIN { exit !(duration < 30) }' || {
    echo "Brief notification sound must be under 30 seconds: $brief ($brief_duration s)" >&2
    exit 1
  }
done

echo "Prepared three distinct full Athan recordings and three short notification clips."

# User-provided Salawat reminder recording. Keep the full source recording for
# traceability/in-app reuse and create a sub-30-second notification clip.
SALAWAT_URL="https://www.ashefaa.com/jawal/ranat/saly-3ala-mo7amad.mp3"
SALAWAT_SOURCE="$AUDIO_DIR/salawat_notification_source.mp3"
SALAWAT_OUTPUT="$AUDIO_DIR/salawat_notification.mp3"
if [[ ! -s "$SALAWAT_OUTPUT" ]]; then
  curl --fail --location --retry 5 --retry-delay 2 \
    --user-agent "SalawatQuran/1.0 (user-authorized reminder audio)" \
    "$SALAWAT_URL" -o "$SALAWAT_SOURCE"
  ffmpeg -nostdin -hide_banner -loglevel error -y \
    -i "$SALAWAT_SOURCE" -t 28 -vn -ac 1 -ar 22050 -b:a 48k \
    -codec:a libmp3lame "$SALAWAT_OUTPUT"
fi
test -s "$SALAWAT_OUTPUT"
duration="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$SALAWAT_OUTPUT")"
awk -v duration="$duration" 'BEGIN { exit !(duration < 30) }' || {
  echo "Salawat notification sound must be under 30 seconds: $duration s" >&2
  exit 1
}
echo "Prepared the user-authorized Salawat notification clip."
