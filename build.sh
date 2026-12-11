#!/bin/bash
# Builds build/CodeFill.app (universal: Apple Silicon + Intel).
#
#   ./build.sh             build
#   ./build.sh --install   build, copy to ~/Applications and launch
#
# Env: VERSION=1.2.3 sets the app version (used by the release workflow).
#      ARCHS="arm64" builds a single architecture (faster while developing).
set -euo pipefail
cd "$(dirname "$0")"

APP=build/CodeFill.app
ARCHS=${ARCHS:-"arm64 x86_64"}
MIN_MACOS=13.0

rm -rf build
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/"
if [ -n "${VERSION:-}" ]; then
    /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$APP/Contents/Info.plist"
fi

slices=()
for arch in $ARCHS; do
    swiftc -O -swift-version 5 -target "$arch-apple-macos$MIN_MACOS" \
        src/*.swift -o "build/CodeFill-$arch"
    slices+=("build/CodeFill-$arch")
done
lipo -create "${slices[@]}" -output "$APP/Contents/MacOS/CodeFill"
rm -f "${slices[@]}"

# Ad-hoc signature (free, no Apple Developer account). macOS ties the
# Accessibility permission to the signature, so after installing a new build
# the permission has to be granted again.
codesign --force --sign - --identifier local.codefill.CodeFill "$APP"
echo "Built: $APP ($(lipo -archs "$APP/Contents/MacOS/CodeFill"))"

if [ "${1:-}" = "--install" ]; then
    DEST="$HOME/Applications/CodeFill.app"
    pkill -x CodeFill 2>/dev/null || true
    mkdir -p "$HOME/Applications"
    rm -rf "$DEST"
    cp -R "$APP" "$DEST"
    open "$DEST"
    echo "Installed and launched: $DEST"
fi
