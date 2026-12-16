#!/bin/bash
# Tests the code matching, redaction, signature and updater checks of a built app.
#   scripts/test.sh            (after ./build.sh)
set -uo pipefail
cd "$(dirname "$0")/.."
B="build/Code Fill for iCloud.app/Contents/MacOS/CodeFill"
[ -x "$B" ] || { echo "Build first: ./build.sh"; exit 1; }

fail=0
# expect <name> <expected code or "-"> <extra args> <window texts>
expect() {
    local got
    got=$(printf '%s\n' "$4" | "$B" --match $3)
    if [ "$got" = "${2/-/}" ]; then echo "ok    $1"; else echo "FAIL  $1: expected '$2', got '$got'"; fail=1; fi
}

expect "spaced code"        482917 "" $'Enable Password AutoFill for Firefox\nEnter this code in Firefox.\n482 917\nDone'
expect "plain code"         482917 "" $'Enable Password AutoFill for Firefox\n482917'
expect "narrow space"       482917 "" $'Enable Password AutoFill for Firefox\n482 917'
expect "digit boxes"        482917 "" $'Enable Password AutoFill for Firefox\n4\n8\n2\n9\n1\n7\nDone'
expect "czech card"         305816 "" $'Povolit automatické vyplňování hesel pro Firefox\n305 816'
expect "german card"        305816 "" $'Automatisches Ausfüllen für Firefox aktivieren\n305 816'
expect "chrome card"        482917 "" $'Enable Password AutoFill for “Google Chrome”\n482 917'
expect "edge card"          482917 "" $'Enable Password AutoFill for Microsoft Edge\n4\n8\n2\n9\n1\n7'
expect "7-digit number"     -      "" $'Firefox password\nOrder 1234567'
expect "no code"            -      "" $'Enable Password AutoFill for Firefox\nOK'
expect "two codes"          -      "" $'Enable Password AutoFill for Firefox\n111111 or 222222'
big=$'Firefox password chat\n482 917'; for _ in $(seq 70); do big+=$'\nline'; done
expect "big window"         -      "" "$big"

r=$(printf 'code 482 917 and 123456, order 1234567\n' | "$B" --redact)
if [ "$r" = "code XXXXXX and XXXXXX, order 1234567" ]; then echo "ok    redaction"; else echo "FAIL  redaction: $r"; fail=1; fi

sig=$(codesign -dv "$B" 2>&1)
if [[ "$sig" == *"flags="*"runtime"* ]]; then echo "ok    hardened runtime"; else echo "FAIL  hardened runtime missing"; fail=1; fi

for c in "1.0.1 1.0.0 >" "1.0 1.0.0 =" "1.2.0 1.10.0 <" "2.0.0 1.9.9 >"; do
    set -- $c; r=$("$B" --compare-versions "$1" "$2")
    if [ "$r" = "$3" ]; then echo "ok    version $1 $3 $2"; else echo "FAIL  version $1 vs $2: got $r"; fail=1; fi
done
APP="$(dirname "$(dirname "$(dirname "$B")")")"
if [[ "$("$B" --signature)" == *cdhash* ]]; then
    if ! "$B" --verify-update "$APP" >/dev/null; then echo "ok    updater rejects a build not signed by the project"
    else echo "FAIL  updater accepted an ad-hoc build"; fail=1; fi
else
    if "$B" --verify-update "$APP" >/dev/null; then echo "ok    updater accepts the officially signed build"
    else echo "FAIL  updater rejected the official build"; fail=1; fi
fi

own=$("$B" --signature)
if [[ "$own" == *"cdhash"* ]]; then
    echo "note  ad-hoc signed: macOS will ask for the permission again after each build"
elif [[ "$own" == *"certificate"* ]]; then echo "ok    stable signature (permission survives updates)"
else echo "FAIL  signature: $own"; fail=1; fi

[ $fail -eq 0 ] && echo "All tests passed." || { echo "Some tests failed."; exit 1; }
