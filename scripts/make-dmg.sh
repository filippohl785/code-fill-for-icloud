#!/bin/bash
# Builds the installer disk image from build/Code Fill for iCloud.app:
#   scripts/make-dmg.sh [output.dmg]      (default: build/Code-Fill-for-iCloud.dmg)
# Uses dmgbuild (pinned by hash in scripts/dmg-requirements.txt), which writes
# the window layout directly, without scripting Finder.
set -euo pipefail
cd "$(dirname "$0")/.."

APP="build/Code Fill for iCloud.app"
OUT=${1:-build/Code-Fill-for-iCloud.dmg}
VENV=build/dmg-venv
[ -d "$APP" ] || { echo "Build the app first: ./build.sh" >&2; exit 1; }

python3 -m venv "$VENV"
"$VENV/bin/python" -m pip install -q --disable-pip-version-check \
    --require-hashes --only-binary :all: --no-deps -r scripts/dmg-requirements.txt
rm -f "$OUT"
"$VENV/bin/dmgbuild" -s scripts/dmg-settings.py \
    -D app="$APP" -D icon=Resources/AppIcon.icns -D background=Resources/dmg-background.tiff \
    "Code Fill for iCloud" "$OUT" > /dev/null
hdiutil verify -quiet "$OUT"
echo "Built: $OUT"
