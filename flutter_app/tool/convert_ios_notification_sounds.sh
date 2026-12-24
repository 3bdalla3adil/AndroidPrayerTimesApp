#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
AUDIO_DIR="$ROOT/assets/audio"
OUTPUT_DIR="$ROOT/ios/Runner"

if ! command -v ffmpeg >/dev/null 2>&1; then
  if [[ "$(uname -s)" == "Linux" ]]; then
    sudo apt-get update
    sudo apt-get install -y --no-install-recommends ffmpeg
  else
    echo "ffmpeg is required; install it before running this script." >&2
    exit 1
  fi
fi

mkdir -p "$OUTPUT_DIR"
for sound in azan azan_madinah azan_dubai azan_fajr_madinah azan_fajr_makkah salawat; do
  input="$AUDIO_DIR/$sound.mp3"
  output="$OUTPUT_DIR/$sound.wav"
  test -s "$input"
  ffmpeg -nostdin -hide_banner -loglevel error -y \
    -i "$input" -t 29 -ar 22050 -ac 1 -c:a pcm_s16le "$output"
  test -s "$output"
  echo "Prepared $sound.wav ($(wc -c < "$output" | tr -d ' ') bytes)"
done
