#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
PROJECT="ios/Runner.xcodeproj/project.pbxproj"
test -s "$PROJECT"

SOUNDS=(azan_classic_brief.caf azan_traditional_brief.caf azan_calm_brief.caf salawat_notification.caf)
for sound in "${SOUNDS[@]}"; do
  test -s "ios/Runner/$sound"
done

python3 <<'PY'
from pathlib import Path
import re

project = Path("ios/Runner.xcodeproj/project.pbxproj")
text = project.read_text()
sounds = (
    "azan_classic_brief.caf",
    "azan_traditional_brief.caf",
    "azan_calm_brief.caf",
    "salawat_notification.caf",
)
phase_pattern = r"(isa = PBXResourcesBuildPhase;.*?files = \()(.*?)(\);)"
if not re.search(phase_pattern, text, re.S):
    raise SystemExit("Could not find Runner Copy Bundle Resources phase.")

build_records, file_records = [], []
for index, sound in enumerate(sounds, start=1):
    file_id = f"A7A0000000000000000000{index:02X}"
    build_id = f"A7B0000000000000000000{index:02X}"
    file_type = "audio.caf" if sound.endswith(".caf") else "audio.wav"
    if f"{file_id} /* {sound} */" not in text:
        file_records.append(
            f'\t\t{file_id} /* {sound} */ = {{isa = PBXFileReference; '
            f'lastKnownFileType = {file_type}; path = {sound}; sourceTree = "<group>"; }};'
        )
    if f"{build_id} /* {sound} in Resources */" not in text:
        build_records.append(
            f"\t\t{build_id} /* {sound} in Resources */ = "
            f"{{isa = PBXBuildFile; fileRef = {file_id} /* {sound} */; }};"
        )
    if f"{build_id} /* {sound} in Resources */" not in text:
        phase = re.search(phase_pattern, text, re.S)
        text = (
            text[:phase.start(2)] + phase.group(2)
            + f"\n\t\t\t\t{build_id} /* {sound} in Resources */,"
            + text[phase.end(2):]
        )
    if f"{file_id} /* {sound} */" not in text:
        group = re.search(r"(\w+ /\* Runner \*/ = \{[^}]*?children = \()(.*?)(\);)", text, re.S)
        if not group:
            raise SystemExit("Could not find Runner group in project.pbxproj.")
        text = (
            text[:group.start(2)] + group.group(2)
            + f"\n\t\t\t\t{file_id} /* {sound} */,"
            + text[group.end(2):]
        )

if build_records:
    text = text.replace("/* End PBXBuildFile section */", "\n".join(build_records) + "\n/* End PBXBuildFile section */", 1)
if file_records:
    text = text.replace("/* End PBXFileReference section */", "\n".join(file_records) + "\n/* End PBXFileReference section */", 1)
project.write_text(text)
print("Registered the compact CAF clips shared by iOS notifications and AlarmKit.")
PY
