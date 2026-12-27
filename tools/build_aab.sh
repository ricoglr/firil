#!/bin/sh
# Google Play paketi: build/firil.aab
# Mağaza imzası için: FIRIL_KEYSTORE, FIRIL_KEY_ALIAS, FIRIL_KEY_PASS ortam değişkenleri. Yoksa test imzası kullanılır.
. "$(dirname "$0")/env.sh"; T="$H/$SUP/export_templates/4.6.1.stable"
if [ ! -f "$ROOT/android/build/build.gradle" ]; then mkdir -p "$ROOT/android/build"; unzip -qo "$T/android_source.zip" -d "$ROOT/android/build"; touch "$ROOT/android/build/.gdignore"; printf '4.6.1.stable' > "$ROOT/android/.build_version"; fi
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="${FIRIL_KEYSTORE:-$KS}" GODOT_ANDROID_KEYSTORE_RELEASE_USER="${FIRIL_KEY_ALIAS:-androiddebugkey}" GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="${FIRIL_KEY_PASS:-android}"
gd --export-release "Android AAB" build/firil.aab 2>&1 | grep -vE '^\[|savepack|^$|ADDING' | tail -25; ls -lh "$ROOT/build/firil.aab"
