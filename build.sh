#!/bin/bash
# Builds "build/Code Fill for iCloud.app" (universal: Apple Silicon + Intel).
#
#   ./build.sh             build
#   ./build.sh --install   build, copy to ~/Applications and launch
#
# Env: VERSION=1.2.3 sets the app version (used by the release workflow).
#      ARCHS="arm64" builds a single architecture (faster while developing).
#      CODESIGN_IDENTITY / CODESIGN_KEYCHAIN sign with the project certificate
#        (set by the release workflow). Locally the maintainer's keychain in
#        ~/.config/code-fill-for-icloud/signing is used when present.
#      REQUIRE_SIGNING=1 fails unless the official project certificate signed it.
set -euo pipefail
cd "$(dirname "$0")"

NAME="Code Fill for iCloud"
BUNDLE_ID=io.github.filippohl785.CodeFillForICloud
EXEC=CodeFill
APP="build/$NAME.app"
ARCHS=${ARCHS:-"arm64 x86_64"}
MIN_MACOS=13.0
# SHA-1 of the official project signing certificate (public information).
# macOS remembers the Accessibility permission by this certificate, so every
# release signed with it keeps the permission across updates.
OFFICIAL_CERT_SHA1=18da1194c3afd86efb3e2372a065ce4a41831740

rm -rf build
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/"
if [ -n "${VERSION:-}" ]; then
    [[ "$VERSION" =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?$ ]] || { echo "Invalid VERSION: $VERSION" >&2; exit 1; }
    /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$APP/Contents/Info.plist"
    /usr/libexec/PlistBuddy -c "Set :CFBundleVersion $VERSION" "$APP/Contents/Info.plist"
fi

slices=()
for arch in $ARCHS; do
    swiftc -O -swift-version 5 -target "$arch-apple-macos$MIN_MACOS" \
        src/*.swift -o "build/$EXEC-$arch"
    slices+=("build/$EXEC-$arch")
done
lipo -create "${slices[@]}" -output "$APP/Contents/MacOS/$EXEC"
rm -f "${slices[@]}"

# Signing. Always with the hardened runtime: macOS then refuses to inject
# foreign code (DYLD_INSERT_LIBRARIES, unsigned libraries, debuggers) into a
# process that holds the Accessibility permission.
IDENTITY=${CODESIGN_IDENTITY:-}
KEYCHAIN=${CODESIGN_KEYCHAIN:-}
LOCAL_SIGNING="$HOME/.config/code-fill-for-icloud/signing"
if [ -z "$IDENTITY" ] && [ -f "$LOCAL_SIGNING/signing.keychain-db" ]; then
    IDENTITY="Code Fill for iCloud Signing"
    KEYCHAIN="$LOCAL_SIGNING/signing.keychain-db"
    security unlock-keychain -p "$(cat "$LOCAL_SIGNING/keychain-password")" "$KEYCHAIN"
fi
if [ -n "$IDENTITY" ]; then
    codesign --force --options runtime --timestamp=none ${KEYCHAIN:+--keychain "$KEYCHAIN"} \
        --sign "$IDENTITY" --identifier "$BUNDLE_ID" "$APP"
    SIGNED_BY="certificate \"$IDENTITY\""
else
    # Ad-hoc (no certificate): fine for trying things out, but macOS treats
    # every such build as a new app and asks for the permission again.
    codesign --force --options runtime --sign - --identifier "$BUNDLE_ID" "$APP"
    SIGNED_BY="ad-hoc"
fi
codesign --verify --strict "$APP"
if [ "${REQUIRE_SIGNING:-}" = "1" ]; then
    codesign -d -r- "$APP" 2>&1 | grep -qiE "certificate (leaf|root) = H\"$OFFICIAL_CERT_SHA1\"" \
        || { echo "Not signed with the official certificate ($OFFICIAL_CERT_SHA1)" >&2; exit 1; }
fi
echo "Built: $APP ($(lipo -archs "$APP/Contents/MacOS/$EXEC"), signed $SIGNED_BY)"

if [ "${1:-}" = "--install" ]; then
    DEST="$HOME/Applications/$NAME.app"
    pkill -x "$EXEC" 2>/dev/null || true
    mkdir -p "$HOME/Applications"
    rm -rf "$DEST"
    cp -R "$APP" "$DEST"
    open "$DEST"
    echo "Installed and launched: $DEST"
fi
