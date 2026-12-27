#!/bin/sh
# Xcode projesi: build/ios/firil.xcodeproj   (TEAM=ABCDE12345 tools/build_ios.sh ile kendi Apple ekip kimliğini ver)
. "$(dirname "$0")/env.sh"; mkdir -p "$ROOT/build/ios"
gd --export-debug "iOS" build/ios/firil.ipa 2>&1 | grep -vE '^\[|savepack|^$' | tail -15
"$ROOT/tools/ios/patch.sh" "$ROOT/build/ios" || exit 1
[ -n "$TEAM" ] && sed -i '' "s/XXXXXXXXXX/$TEAM/g" "$ROOT/build/ios/firil.xcodeproj/project.pbxproj"; ls "$ROOT/build/ios"
