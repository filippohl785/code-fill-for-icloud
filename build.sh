#!/bin/bash
# Sestaví CodeFill.app do build/.
#   ./build.sh            jen sestavit
#   ./build.sh --install  sestavit, nainstalovat do ~/Applications,
#                         přidat do přihlašovacích položek a spustit
set -euo pipefail
cd "$(dirname "$0")"

APP=build/CodeFill.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp Info.plist "$APP/Contents/Info.plist"
swiftc -O -swift-version 5 src/main.swift -o "$APP/Contents/MacOS/CodeFill"
# Ad-hoc podpis: macOS váže oprávnění Zpřístupnění na podpis, takže po
# každém novém sestavení je potřeba oprávnění povolit znovu.
codesign --force --sign - --identifier local.codefill.CodeFill "$APP"
echo "Sestaveno: $APP"

if [ "${1:-}" = "--install" ]; then
    DEST="$HOME/Applications/CodeFill.app"
    pkill -x CodeFill 2>/dev/null || true
    mkdir -p "$HOME/Applications"
    rm -rf "$DEST"
    cp -R "$APP" "$DEST"
    "$DEST/Contents/MacOS/CodeFill" --register-login || echo "Přihlašovací položku se nepodařilo přidat."
    open "$DEST"
    echo "Nainstalováno a spuštěno: $DEST"
fi
