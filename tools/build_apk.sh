#!/bin/sh
# Test APK'sı üretir: build/firil-debug.apk
. "$(dirname "$0")/env.sh"; gd --export-debug "Android" build/firil-debug.apk 2>&1 | grep -vE '^\[|savepack|^$' | tail -15; ls -lh "$ROOT/build/firil-debug.apk"
