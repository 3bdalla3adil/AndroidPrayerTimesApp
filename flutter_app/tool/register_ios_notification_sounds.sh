#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
PROJECT="ios/Runner.xcodeproj/project.pbxproj"
test -s "$PROJECT"

for sound in azan azan_madinah azan_dubai azan_fajr_madinah azan_fajr_makkah salawat; do
  test -s "ios/Runner/$sound.wav"
done

python3 - <<'PY'
from pathlib import Path
import re

project = Path("ios/Runner.xcodeproj/project.pbxproj")
text = project.read_text()
sounds = ("azan.wav", "azan_madinah.wav", "azan_dubai.wav", "azan_fajr_madinah.wav", "azan_fajr_makkah.wav", "salawat.wav")
phase_pattern = r"(isa = PBXResourcesBuildPhase;.*?files = \()(.*?)(\);)"
phase = re.search(phase_pattern, text, re.S)
if not phase:
    raise SystemExit("Could not find Runner Copy Bundle Resources file list.")

build_records = []
file_records = []
for index, sound in enumerate(sounds):
    file_id = f"A7A0000000000000000000{index+1:02X}"
    build_id = f"A7B0000000000000000000{index+1:02X}"
    if f"\t\t{file_id} /* {sound} */" not in text:
        file_records.append(f"\t\t{file_id} /* {sound} */ = {{isa = PBXFileReference; lastKnownFileType = audio.wav; path = {sound}; sourceTree = \"<group>\"; }};")
    if f"\t\t{build_id} /* {sound} in Resources */" not in text:
        build_records.append(f"\t\t{build_id} /* {sound} in Resources */ = {{isa = PBXBuildFile; fileRef = {file_id} /* {sound} */; }};")
    if f"{build_id} /* {sound} in Resources */" not in text:
        phase = re.search(phase_pattern, text, re.S)
        text = text[:phase.start(2)] + phase.group(2) + f"\n\t\t\t\t{build_id} /* {sound} in Resources */," + text[phase.end(2):]
    if f"{file_id} /* {sound} */" not in text:
        group = re.search(r"(\w+ /\* Runner \*/ = \{[^}]*?children = \()(.*?)(\);)", text, re.S)
        if not group:
            raise SystemExit("Could not find Runner group in project.pbxproj.")
        text = text[:group.start(2)] + group.group(2) + f"\n\t\t\t\t{file_id} /* {sound} */," + text[group.end(2):]

if build_records:
    text = text.replace("/* End PBXBuildFile section */", "\n".join(build_records) + "\n/* End PBXBuildFile section */", 1)
if file_records:
    text = text.replace("/* End PBXFileReference section */", "\n".join(file_records) + "\n/* End PBXFileReference section */", 1)
project.write_text(text)
print("Registered six notification WAV files in Runner Copy Bundle Resources.")
PY
