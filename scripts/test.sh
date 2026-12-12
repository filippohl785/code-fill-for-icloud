#!/bin/bash
# Tests the code-matching and redaction logic of a built app.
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
expect "german, unknown"    -      "" $'Automatisches Ausfüllen für Firefox aktivieren\n305 816'
expect "german, known"      305816 "--known-owner" $'Automatisches Ausfüllen für Firefox aktivieren\n305 816'
expect "no Firefox"         -      "--known-owner" $'Enable Password AutoFill\n482 917'
expect "7-digit number"     -      "" $'Firefox password\nOrder 1234567'
expect "no code"            -      "" $'Enable Password AutoFill for Firefox\nOK'
expect "two codes"          -      "" $'Enable Password AutoFill for Firefox\n111111 or 222222'
big=$'Firefox password chat\n482 917'; for _ in $(seq 70); do big+=$'\nline'; done
expect "big window"         -      "--known-owner" "$big"

r=$(printf 'code 482 917 and 123456, order 1234567\n' | "$B" --redact)
if [ "$r" = "code XXXXXX and XXXXXX, order 1234567" ]; then echo "ok    redaction"; else echo "FAIL  redaction: $r"; fail=1; fi

sig=$(codesign -dv "$B" 2>&1)
if [[ "$sig" == *"flags="*"runtime"* ]]; then echo "ok    hardened runtime"; else echo "FAIL  hardened runtime missing"; fail=1; fi

own=$("$B" --signature)
if [[ "$own" == *"cdhash"* ]]; then
    echo "note  ad-hoc signed: macOS will ask for the permission again after each build"
elif [[ "$own" == *"certificate"* ]]; then echo "ok    stable signature (permission survives updates)"
else echo "FAIL  signature: $own"; fail=1; fi

[ $fail -eq 0 ] && echo "All tests passed." || { echo "Some tests failed."; exit 1; }
