#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FONT_DIR="$ROOT/assets/fonts"
FONT="$FONT_DIR/KFGQPC-Hafs-Uthmanic-Script.ttf"
URL="https://cdn.jsdelivr.net/gh/thetruetruth/quran-data-kfgqpc@main/hafs/font/hafs.18.ttf"

mkdir -p "$FONT_DIR"

if [[ -s "$FONT" ]]; then
  SIZE="$(wc -c < "$FONT" | tr -d ' ')"
  if [[ "$SIZE" -ge 200000 ]]; then
    echo "KFGQPC Hafs font already present: $FONT ($SIZE bytes)"
    exit 0
  fi
fi

echo "Downloading KFGQPC Hafs Uthmanic Script v18..."
if ! curl --fail --location --retry 3 --retry-delay 2 --connect-timeout 20 --max-time 120 "$URL" -o "$FONT"; then
  echo "Primary font CDN failed; retrying from the source Git repository..."
  curl --fail --location --retry 3 --retry-delay 2 --connect-timeout 20 --max-time 120 \
    "https://raw.githubusercontent.com/thetruetruth/quran-data-kfgqpc/main/hafs/font/hafs.18.ttf" \
    -o "$FONT"
fi

SIZE="$(wc -c < "$FONT" | tr -d ' ')"
if [[ "$SIZE" -lt 200000 ]]; then
  echo "Downloaded font is unexpectedly small: $SIZE bytes" >&2
  rm -f "$FONT"
  exit 1
fi

echo "KFGQPC Hafs font ready: $FONT ($SIZE bytes)"

# Supplement the KFGQPC font for Unicode Quranic annotation marks whose
# combining anchors are not consistently honored by every Flutter platform.
AMIRI_FONT="$FONT_DIR/AmiriQuran-Regular.ttf"
AMIRI_URL="https://raw.githubusercontent.com/google/fonts/main/ofl/amiriquran/AmiriQuran-Regular.ttf"
mkdir -p "$FONT_DIR"
if [[ ! -s "$AMIRI_FONT" ]] || [[ "$(wc -c < "$AMIRI_FONT" | tr -d ' ')" -lt 100000 ]]; then
  echo "Downloading Amiri Quran annotation fallback font..."
  curl --fail --location --retry 3 --retry-delay 2 --connect-timeout 20 --max-time 120 "$AMIRI_URL" -o "$AMIRI_FONT"
fi
AMIRI_SIZE="$(wc -c < "$AMIRI_FONT" | tr -d ' ')"
if [[ "$AMIRI_SIZE" -lt 100000 ]]; then
  echo "Downloaded Amiri Quran font is unexpectedly small: $AMIRI_SIZE bytes" >&2
  rm -f "$AMIRI_FONT"
  exit 1
fi
echo "Amiri Quran annotation font ready: $AMIRI_FONT ($AMIRI_SIZE bytes)"
