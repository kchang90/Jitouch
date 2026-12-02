#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
out="$(mktemp -d)"
trap 'rm -rf "$out"' EXIT
engine=jitouch/Jitouch
cc=(xcrun clang -arch arm64 -mmacosx-version-min=13.0 -I"$engine" -Imodern/settings -fblocks -Wno-deprecated-declarations)
# Inspect the Quartz events without sending shortcuts to the test machine.
"${cc[@]}" -DJTKeyboardEventPost=JTTestPost -c "$engine/KeyUtility.m" -o "$out/keys.o"
"${cc[@]}" -fobjc-weak tests/JTPracticeIntegrationTests.m "$out/keys.o" \
    "$engine"/*.c "$engine"/{CursorView,CursorWindow,GestureView,GestureWindow,JTCloseStrategy,Settings,SizeHistory}.m \
    modern/settings/JTThreeFingerGestureSafety.m -F/System/Library/PrivateFrameworks \
    -framework MultitouchSupport -framework Cocoa -framework Carbon -framework IOKit -framework ScriptingBridge -o "$out/tests"
"$out/tests"
