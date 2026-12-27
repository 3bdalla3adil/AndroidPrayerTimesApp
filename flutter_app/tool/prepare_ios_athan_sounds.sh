#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
bash tool/fetch_athan_sounds.sh
bash tool/convert_ios_notification_sounds.sh
bash tool/register_ios_notification_sounds.sh
echo "Prepared and registered brief notification and full AlarmKit Athan audio."
