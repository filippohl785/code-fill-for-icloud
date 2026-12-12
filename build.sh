#!/bin/bash
# Builds "build/Code Fill for iCloud.app" (universal: Apple Silicon + Intel).
#
#   ./build.sh             build
#   ./build.sh --install   build, copy to ~/Applications and launch
#
# Env: VERSION=1.2.3 sets the app version (used by the release workflow).
#      ARCHS="arm64" builds a single architecture (faster while developing).
set -euo pipefail
cd "$(dirname "$0")"

NAME="Code Fill for iCloud"
BUNDLE_ID=io.github.filippohl785.CodeFillForICloud
EXEC=CodeFill
APP="build/$NAME.app"
ARCHS=${ARCHS:-"arm64 x86_64"}
MIN_MACOS=13.0

rm -rf build
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/"
if [ -n "${VERSION:-}" ]; then
    [[ "$VERSION" =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?$ ]] || { echo "Invalid VERSION: $VERSION" >&2; exit 1; }
    /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$APP/Contents/Info.plist"
fi

slices=()
for arch in $ARCHS; do
    swiftc -O -swift-version 5 -target "$arch-apple-macos$MIN_MACOS" \
        src/*.swift -o "build/$EXEC-$arch"
    slices+=("build/$EXEC-$arch")
done
lipo -create "${slices[@]}" -output "$APP/Contents/MacOS/$EXEC"
rm -f "${slices[@]}"

# Ad-hoc signature (free, no Apple Developer account) with the hardened
# runtime: macOS then refuses to inject foreign code (DYLD_INSERT_LIBRARIES,
# unsigned libraries, debuggers) into a process that holds the Accessibility
# permission. macOS ties that permission to the signature, so after
# installing a new build the permission has to be granted again.
codesign --force --options runtime --sign - --identifier "$BUNDLE_ID" "$APP"
codesign --verify --strict "$APP"
echo "Built: $APP ($(lipo -archs "$APP/Contents/MacOS/$EXEC"))"

if [ "${1:-}" = "--install" ]; then
    DEST="$HOME/Applications/$NAME.app"
    pkill -x "$EXEC" 2>/dev/null || true
    mkdir -p "$HOME/Applications"
    rm -rf "$DEST"
    cp -R "$APP" "$DEST"
    open "$DEST"
    echo "Installed and launched: $DEST"
fi
