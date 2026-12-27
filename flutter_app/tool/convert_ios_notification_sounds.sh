#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
AUDIO_DIR="$ROOT/assets/audio"
OUTPUT_DIR="$ROOT/ios/Runner"
SOUNDS=(azan_classic azan_traditional)

command -v ffmpeg >/dev/null 2>&1 || {
  echo "ffmpeg is required; run tool/fetch_athan_sounds.sh first." >&2
  exit 1
}
mkdir -p "$OUTPUT_DIR"

for sound in "${SOUNDS[@]}"; do
  brief_input="$AUDIO_DIR/${sound}_brief.mp3"
  output="$OUTPUT_DIR/${sound}_brief.caf"
  test -s "$AUDIO_DIR/$sound.mp3"
  test -s "$brief_input"

  # One 28-second IMA4 CAF is shared by local notifications and AlarmKit.
  # This avoids bundling a separate uncompressed WAV copy on iOS.
  ffmpeg -nostdin -hide_banner -loglevel error -y \
    -i "$brief_input" -t 28 -ar 22050 -ac 1 -c:a adpcm_ima_qt -f caf "$output"

  test -s "$output"
  echo "Prepared $sound iOS alarm clip: $(wc -c < "$output" | tr -d ' ') bytes"
done
